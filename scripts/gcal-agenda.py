#!/usr/bin/env python3
"""Agenda for the bar's calendar overlay - via GNOME Online Accounts.

Fetches the OAuth token of the Google account connected in GNOME (Settings
-> Online Accounts) over D-Bus and queries the Google Calendar API directly.
Recurring events are expanded by the API itself (singleEvents=true).

Output: one or two blocks, each  @begin<TAB>epoch of the data, rows, @end.
First what the last successful request brought (instantly, whatever its
age), then the current state unless that was asked for within 5 minutes.
Rows: TSV  YYYY-MM-DD<TAB>HH:MM<TAB>day<TAB>days<TAB>title, sorted.
All-day: empty time. Multi-day all-day events appear on every day of their
duration, "day"/"days" = position and length (1/1 for single-day events).
Usage:  gcal-agenda.py <start YYYY-MM-DD> <end YYYY-MM-DD>
Exit 0 = the last block is current, 3 = no Google account connected,
4 = Google not reachable, 5 = the account has to sign in again.
"""

import json
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, time as dtime, timedelta
from pathlib import Path

CACHE_FILE = Path.home() / ".cache/gcal-agenda-v2.json"
CACHE_SECONDS = 300
CACHE_RANGES = 24     # months kept for offline use
# System time zone (TZ / /etc/localtime), so the script follows time.timeZone
LOCAL_TZ = datetime.now().astimezone().tzinfo
GOA = "org.gnome.OnlineAccounts"


def busctl(*args: str) -> dict:
    out = subprocess.run(
        ["busctl", "--user", "--json=short", *args],
        capture_output=True, text=True, check=True,
    ).stdout
    return json.loads(out)


def google_tokens() -> list[str]:
    objs = busctl("call", GOA, "/org/gnome/OnlineAccounts",
                  "org.freedesktop.DBus.ObjectManager", "GetManagedObjects")
    tokens = []
    for path, ifaces in objs["data"][0].items():
        acc = ifaces.get(f"{GOA}.Account", {})
        if acc.get("ProviderType", {}).get("data") != "google":
            continue
        if acc.get("CalendarDisabled", {}).get("data") is True:
            continue
        reply = busctl("call", GOA, path, f"{GOA}.OAuth2Based", "GetAccessToken")
        tokens.append(reply["data"][0])
    return tokens


def api(token: str, url: str) -> dict:
    req = urllib.request.Request(url, headers={"Authorization": f"Bearer {token}"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.load(r)


def collect(start: date, end: date) -> list[tuple[str, str, int, int, str]]:
    tokens = google_tokens()
    if not tokens:
        print("NO_CONFIG", file=sys.stderr)
        sys.exit(3)

    time_min = datetime.combine(start, dtime.min, tzinfo=LOCAL_TZ).isoformat()
    time_max = datetime.combine(end, dtime.max, tzinfo=LOCAL_TZ).isoformat(timespec="seconds")
    rows = []
    for token in tokens:
        cals = api(token, "https://www.googleapis.com/calendar/v3/users/me/calendarList"
                          "?fields=items(id,selected)")
        def fetch(cal, token=token):
            q = urllib.parse.urlencode({
                "singleEvents": "true",
                "orderBy": "startTime",
                "timeMin": time_min,
                "timeMax": time_max,
                "maxResults": "250",
                "fields": "items(summary,start,end)",
            })
            cal_id = urllib.parse.quote(cal["id"], safe="")
            return api(token, f"https://www.googleapis.com/calendar/v3/calendars/{cal_id}/events?{q}")
        # only calendars that are visible in the Google UI too
        shown = [c for c in cals.get("items", []) if c.get("selected") is True]
        with ThreadPoolExecutor(6) as pool:
            answers = list(pool.map(fetch, shown))
        for data in answers:
            for ev in data.get("items", []):
                s = ev.get("start", {})
                title = ev.get("summary", "(untitled)")
                if "dateTime" in s:
                    local = datetime.fromisoformat(s["dateTime"]).astimezone(LOCAL_TZ)
                    rows.append((local.date().isoformat(), local.strftime("%H:%M"), 1, 1, title))
                elif "date" in s:
                    # All-day: end.date is exclusive -> one entry per day
                    first = date.fromisoformat(s["date"])
                    last = date.fromisoformat(ev.get("end", {}).get("date", s["date"])) - timedelta(days=1)
                    total = max(1, (last - first).days + 1)
                    for i in range(total):
                        day = first + timedelta(days=i)
                        if start <= day <= end:
                            rows.append((day.isoformat(), "", i + 1, total, title))
    return sorted(rows)


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: gcal-agenda.py <start> <end>", file=sys.stderr)
        return 2
    start, end = sys.argv[1], sys.argv[2]

    try:
        cache = json.loads(CACHE_FILE.read_text())
    except (OSError, ValueError):
        cache = {}
    # {range: {"time": epoch, "rows": [...]}}
    cache = {k: v for k, v in cache.items() if isinstance(v, dict)}

    def show(entry):
        print(f"@begin\t{int(entry['time'])}")
        for d, t, idx, total, title in entry["rows"]:
            print(f"{d}\t{t}\t{idx}\t{total}\t{' '.join(title.split())}")
        print("@end", flush=True)

    key = f"{start}..{end}"
    if key in cache:
        show(cache[key])
        if time.time() - cache[key]["time"] < CACHE_SECONDS:
            return 0
    try:
        rows = collect(date.fromisoformat(start), date.fromisoformat(end))
    except urllib.error.HTTPError as e:
        print(e, file=sys.stderr)
        return 5 if e.code in (401, 403) else 4
    except (OSError, ValueError, subprocess.CalledProcessError) as e:
        print(e, file=sys.stderr)
        return 4
    cache[key] = {"time": time.time(), "rows": rows}
    show(cache[key])
    cache = dict(sorted(cache.items(), key=lambda kv: -kv[1]["time"])[:CACHE_RANGES])
    CACHE_FILE.parent.mkdir(parents=True, exist_ok=True)
    CACHE_FILE.touch(mode=0o600)
    CACHE_FILE.chmod(0o600)
    CACHE_FILE.write_text(json.dumps(cache))
    return 0


if __name__ == "__main__":
    sys.exit(main())

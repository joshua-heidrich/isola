#!/usr/bin/env python3
"""Playlists and song search for the media island - via the Spotify Web API.

Playing needs none of this: the island hands a spotify: URI to the running
app over MPRIS. Only the lists come from the web, with a client ID of the
user's own (developer.spotify.com, needs Premium) and a sign-in in the
browser (OAuth with PKCE, no secret). What it may read: the playlists.

  spotify.py status                  {"state": "ok" | "login" | "setup"}
  spotify.py login [client id]       opens the browser, waits for the answer
  spotify.py logout                  forgets the sign-in, keeps the client ID
  spotify.py playlists               one or two lines: the last known, the current;
                                     "liked" is the URI of the liked songs
  spotify.py search <offset> <text>  ten songs

Every line of output is a JSON object. "error" in it is one of: setup (no
client ID), login (sign in again), offline, limit (too many requests),
denied (Spotify refuses: no Premium, or not a user of the app), failed.
"""

import base64
import fcntl
import hashlib
import json
import os
import re
import secrets
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

HOME = Path.home()
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "isola/spotify.json"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "isola/spotify-playlists.json"
ACCOUNTS = "https://accounts.spotify.com"
API = "https://api.spotify.com/v1"
# The address registered with the app. With PKCE any other port works too
PORT = 8898
SCOPE = "playlist-read-private playlist-read-collaborative"
LOGIN_SECONDS = 300
PAGE = 10             # the most a search gives at once
MAX_PLAYLISTS = 500


class Fail(Exception):
    """Carries the word for "error"."""


def say(**data):
    print(json.dumps(data), flush=True)


# ---- State: client ID and tokens, readable by the user only ----
def load() -> dict:
    try:
        data = json.loads(STATE.read_text())
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def write_private(path: Path, text: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(f"{path.name}.{os.getpid()}")
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
        f.write(text)
    tmp.replace(path)


@contextmanager
def locked():
    """One at a time: a refresh can replace the refresh token."""
    STATE.parent.mkdir(parents=True, exist_ok=True)
    with open(STATE.with_suffix(".lock"), "w") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        yield


# ---- Tokens ----
def token_request(**form) -> dict:
    req = urllib.request.Request(f"{ACCOUNTS}/api/token", data=urllib.parse.urlencode(form).encode())
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.load(r)


def keep(state: dict, answer: dict):
    state["access"] = answer["access_token"]
    state["expires"] = time.time() + answer.get("expires_in", 3600) - 60
    # Not always a new one; then the old one stays valid
    state["refresh"] = answer.get("refresh_token") or state.get("refresh")
    write_private(STATE, json.dumps(state))


def access_token(rejected: str | None = None) -> str:
    with locked():
        state = load()
        if not state.get("client"):
            raise Fail("setup")
        if not state.get("refresh"):
            raise Fail("login")
        if state.get("access") not in (None, rejected) and time.time() < state.get("expires", 0):
            return state["access"]
        try:
            keep(state, token_request(grant_type="refresh_token", refresh_token=state["refresh"],
                                      client_id=state["client"]))
        except urllib.error.HTTPError as e:
            if e.code not in (400, 401):
                raise
            # Expired (after 180 days) or revoked
            write_private(STATE, json.dumps({"client": state["client"]}))
            raise Fail("login") from e
        return state["access"]


def api(path: str, **query) -> dict:
    url = f"{API}/{path}?{urllib.parse.urlencode(query)}"
    token = access_token()
    for last in (False, True):
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {token}"})
        try:
            with urllib.request.urlopen(req, timeout=10) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code == 401 and not last:
                token = access_token(rejected=token)
                continue
            raise Fail({401: "login", 403: "denied", 429: "limit"}.get(e.code, "failed")) from e
    raise Fail("failed")


# ---- Commands ----
def picture(images, least: int) -> str:
    """The smallest picture that is still at least that wide."""
    images = [i for i in images or [] if i and i.get("url")]
    if not images:
        return ""
    fitting = [i for i in images if (i.get("width") or 10_000) >= least]
    return min(fitting or images[:1], key=lambda i: i.get("width") or 10_000)["url"]


def liked_songs() -> str:
    """They are no playlist to the API, but the app plays them under this URI."""
    user = load().get("user")
    if not user:
        user = api("me")["uri"]
        with locked():
            state = load()
            if state.get("refresh"):
                write_private(STATE, json.dumps(state | {"user": user}))
    return f"{user}:collection"


def playlists():
    try:
        known = json.loads(CACHE.read_text())
    except (OSError, ValueError):
        known = None
    if not isinstance(known, dict):
        known = None
    if known and load().get("refresh"):
        say(**known)

    found, offset = [], 0
    while offset < MAX_PLAYLISTS:
        page = api("me/playlists", limit=50, offset=offset)
        for p in page.get("items") or []:
            if not p:
                continue
            found.append({
                "uri": p["uri"],
                "name": p.get("name") or "Untitled",
                "owner": (p.get("owner") or {}).get("display_name") or "",
                "count": (p.get("items") or p.get("tracks") or {}).get("total"),
                "art": picture(p.get("images"), 300),
            })
        offset += 50
        if not page.get("next"):
            break
    current = {"liked": liked_songs(), "playlists": found}
    if current != known:
        write_private(CACHE, json.dumps(current))
    say(**current)


def search(offset: int, text: str):
    page = api("search", q=text[:250], type="track", limit=PAGE, offset=offset)["tracks"]
    say(offset=offset, more=bool(page.get("next")), songs=[{
        "uri": t["uri"],
        "name": t.get("name") or "",
        "artist": ", ".join(a["name"] for a in t.get("artists") or []),
        "album": (t.get("album") or {}).get("name") or "",
        "seconds": (t.get("duration_ms") or 0) // 1000,
        "explicit": bool(t.get("explicit")),
        "art": picture((t.get("album") or {}).get("images"), 100),
    } for t in page.get("items") or [] if t])


ANSWER = """<!doctype html><meta charset="utf-8"><title>Spotify</title>
<style>body{{font:20px system-ui;display:grid;place-content:center;height:90vh;text-align:center;
color-scheme:dark light}}</style><h2>{0}</h2><p>{1}</p>"""


def login(client: str | None):
    with locked():
        state = load()
        if client:
            if not re.fullmatch(r"[0-9a-f]{32}", client):
                raise Fail("setup")
            if client != state.get("client"):
                state = {"client": client}
                write_private(STATE, json.dumps(state))
    if not state.get("client"):
        raise Fail("setup")

    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    nonce = secrets.token_urlsafe(16)
    result = {}

    class Callback(BaseHTTPRequestHandler):
        timeout = 5       # a connection that says nothing must not block the wait

        def do_GET(self):
            url = urllib.parse.urlparse(self.path)
            query = dict(urllib.parse.parse_qsl(url.query))
            if url.path != "/callback" or not secrets.compare_digest(
                    query.get("state", "").encode(), nonce.encode()):
                self.send_error(404)
                return
            result.update(query)
            good = "code" in query
            body = ANSWER.format(*(("Connected", "Your playlists are in the media island now. This tab can be closed.")
                                   if good else ("Not connected", "Spotify did not give access."))).encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_):
            pass

    try:
        server = HTTPServer(("127.0.0.1", PORT), Callback)
    except OSError:
        server = HTTPServer(("127.0.0.1", 0), Callback)
    redirect = f"http://127.0.0.1:{server.server_port}/callback"
    subprocess.Popen(["xdg-open", f"{ACCOUNTS}/authorize?" + urllib.parse.urlencode({
        "client_id": state["client"], "response_type": "code", "redirect_uri": redirect,
        "scope": SCOPE, "state": nonce, "code_challenge_method": "S256", "code_challenge": challenge,
    })], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

    end = time.time() + LOGIN_SECONDS
    with server:
        while not result and time.time() < end:
            server.timeout = max(0.1, end - time.time())
            server.handle_request()
    if "code" not in result:
        raise Fail("login")
    answer = token_request(grant_type="authorization_code", code=result["code"], redirect_uri=redirect,
                           client_id=state["client"], code_verifier=verifier)
    with locked():
        keep({"client": state["client"]}, answer)
    CACHE.unlink(missing_ok=True)     # may be another account
    say(state="ok")


def main() -> int:
    args = sys.argv[1:]
    try:
        match args:
            case ["status"]:
                state = load()
                say(state="ok" if state.get("refresh") else "login" if state.get("client") else "setup")
            case ["login"]:
                login(None)
            case ["login", client]:
                login(client.strip().lower())
            case ["logout"]:
                with locked():
                    write_private(STATE, json.dumps({k: v for k, v in load().items() if k == "client"}))
                CACHE.unlink(missing_ok=True)
                say(state="login")
            case ["playlists"]:
                playlists()
            case ["search", offset, text]:
                search(int(offset), text)
            case _:
                print(__doc__, file=sys.stderr)
                return 2
    except Fail as e:
        say(error=str(e))
        return 1
    except urllib.error.HTTPError as e:
        print(e, file=sys.stderr)
        say(error="failed")
        return 1
    except OSError as e:          # URLError and timeouts too
        print(e, file=sys.stderr)
        say(error="offline")
        return 1
    except (KeyError, ValueError) as e:
        print(repr(e), file=sys.stderr)
        say(error="failed")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())

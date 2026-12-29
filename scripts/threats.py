"""How dangerous a CVE is in practice, for security-audit.py and
security-fixes.py. CVSS says what a hole could do, these two lists say
whether anybody uses it:

  KEV   CISA's list of CVEs that are known to be exploited
  EPSS  FIRST's estimate how likely a CVE is to be exploited within 30 days

Both are downloaded whole, once a day, and looked up here: nobody learns
what is installed on this machine.
"""
import gzip
import json
import os
import re
import time
import urllib.request
from pathlib import Path

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "quickshell/threats"
FEEDS = {
    "kev.json": "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json",
    "epss.csv.gz": "https://epss.empiricalsecurity.com/epss_scores-current.csv.gz",
}
MAX_AGE = 20 * 3600
STALE = 7 * 86400
SEVERE = 7.0            # CVSS: high and critical
LIMIT = 64 << 20


def parse(name, raw):
    """The feed as a dict by CVE id; raises ValueError when it is not one"""
    if name == "kev.json":
        out = {v["cveID"]: v.get("dateAdded", "") for v in json.loads(raw)["vulnerabilities"]}
    else:
        rows = (line.split(",") for line in gzip.decompress(raw).decode().splitlines())
        out = {r[0]: float(r[1]) for r in rows if r[0].startswith("CVE-")}
    if len(out) < 500:
        raise ValueError(f"{name}: only {len(out)} entries")
    return out


def refresh():
    """Downloads what is older than a day. A feed that cannot be loaded or
    read leaves the last good one in place."""
    CACHE.mkdir(parents=True, exist_ok=True)
    for name, url in FEEDS.items():
        path = CACHE / name
        if age(name) < MAX_AGE:
            continue
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "security-audit"})
            with urllib.request.urlopen(req, timeout=30) as r:
                raw = r.read(LIMIT)
            parse(name, raw)
        except (OSError, ValueError, KeyError, TypeError, EOFError):
            continue
        tmp = path.with_name(name + ".tmp")
        tmp.write_bytes(raw)
        tmp.replace(path)
        _loaded.pop(name, None)


def age(name):
    try:
        return time.time() - (CACHE / name).stat().st_mtime
    except OSError:
        return float("inf")


_loaded = {}     # parsed feeds of this process


def feed(name):
    if name not in _loaded:
        try:
            _loaded[name] = parse(name, (CACHE / name).read_bytes())
        except (OSError, ValueError, KeyError, TypeError, EOFError):
            _loaded[name] = {}
    return _loaded[name]


def exploited():
    """{CVE id: day it was listed} of everything known to be exploited"""
    return feed("kev.json")


def problems():
    """What to say when the lists are missing or old, [] when all is well"""
    if not exploited():
        return ["CISA's list of exploited vulnerabilities could not be loaded, so none are marked"]
    days = int(age("kev.json") // 86400)
    return [f"CISA's list of exploited vulnerabilities is {days} days old"] if age("kev.json") > STALE else []


def severe(cve, score):
    """Worth a fix of its own: high severity, or used by attackers"""
    return score >= SEVERE or cve in exploited()


def annotate(cves):
    """Adds `exploited` (day) and `epss` to CVE entries, the most pressing
    first: exploited, then likely to be, then severe"""
    kev, epss = exploited(), feed("epss.csv.gz")
    for c in cves:
        if c["id"] in kev:
            c["exploited"] = kev[c["id"]]
        if c["id"] in epss:
            c["epss"] = epss[c["id"]]
    cves.sort(key=urgency)
    return cves


def urgency(c):
    """Sort key. EPSS counts in steps, below one percent it says nothing."""
    p = c.get("epss", 0)
    step = 3 if p >= 0.5 else 2 if p >= 0.1 else 1 if p >= 0.01 else 0
    return (0 if c.get("exploited") else 1, -step, -c["score"], -p, c["id"])


def tally(items, fixed=None):
    """How many packages are open at which level, each counted once at its
    worst: {exploited, critical, high, unrated}. `fixed`: {(package,
    version): CVE ids} that do not count. Unrated is a kernel with known
    holes nobody has scored."""
    out = dict.fromkeys(("exploited", "critical", "high", "unrated"), 0)
    for i in items:
        gone = (fixed or {}).get((i["pname"], i["version"]), ())
        cves = [c for c in i["cves"] if c["id"] not in gone]
        top = max((c["score"] for c in cves), default=0)
        if any(c.get("exploited") for c in cves):
            out["exploited"] += 1
        elif top >= 9:
            out["critical"] += 1
        elif top >= SEVERE:
            out["high"] += 1
        elif i.get("kernel") and cves:
            out["unrated"] += 1
    return out


def numbers(version):
    return [int(x) for x in re.findall(r"\d+", version)[:4]]


def release_has_fix(record, package, version):
    """True when the OSV record of a CVE says that this release has the fix:
    `version` is a fixed release of the package, or a later one of the same
    series. The second opinion before an exploited CVE leaves the list."""
    fixed = set()
    for a in record.get("affected", []):
        for r in a.get("ranges", []):
            name = (a.get("package") or {}).get("name") or r.get("repo", "")
            name = name.rstrip("/").removesuffix(".git").rsplit("/", 1)[-1].lower()
            if name != package.lower():
                continue
            events = list(r.get("events", [])) if r.get("type") != "GIT" else []
            for x in (r.get("database_specific") or {}).get("extracted_events", []):
                events += x.get("range", [])
            fixed |= {e["fixed"] for e in events if re.match(r"v?\d+(\.\d+)+$", e.get("fixed", ""))}
    have = numbers(version)
    return any(numbers(f)[:2] == have[:2] and have >= numbers(f) for f in fixed)

"""What must not go wrong when the audit weighs vulnerabilities. Run by the
flake check `security-audit`; needs no network."""
import gzip
import importlib.util
import json
import sys
import tempfile
from pathlib import Path

scripts = Path(sys.argv[1])
sys.path.insert(0, str(scripts))
import threats  # noqa: E402


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), scripts / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


audit, fixes = load("security-audit"), load("security-fixes")
USED, LIKELY, SEVERE, MILD = "CVE-2026-1001", "CVE-2026-1002", "CVE-2026-1003", "CVE-2026-1004"
threats._loaded.update({"kev.json": {USED: "2026-12-01"}, "epss.csv.gz": {LIKELY: 0.6, SEVERE: 0.002}})


def cve(id_, score, **more):
    return {"id": id_, "score": score, "description": "", **more}


# Exploited comes first whatever its score, then likely, then severe
order = [c["id"] for c in threats.annotate([cve(MILD, 3.0), cve(SEVERE, 9.8), cve(LIKELY, 5.0), cve(USED, 4.0)])]
assert order == [USED, LIKELY, SEVERE, MILD], order
assert threats.severe(USED, 4.0) and threats.severe(SEVERE, 7.0) and not threats.severe(MILD, 6.9)

# Every package counts once, at its worst; fixed CVEs do not
items = [
    {"pname": "a", "version": "1", "cves": threats.annotate([cve(USED, 4.0), cve(SEVERE, 9.8)])},
    {"pname": "b", "version": "1", "cves": [cve(SEVERE, 9.8)]},
    {"pname": "c", "version": "1", "cves": [cve(MILD, 5.0)]},
    {"pname": "linux", "version": "7", "kernel": True, "cves": [cve(MILD, 0)]},
]
assert threats.tally(items) == {"exploited": 1, "critical": 1, "high": 0, "unrated": 1}
assert threats.tally(items, {("a", "1"): [USED]}) == {"exploited": 0, "critical": 2, "high": 0, "unrated": 1}
cost = lambda **c: audit.penalty_of({"id": "cve", "status": "warn"}, c)  # noqa: E731
assert cost(exploited=1) > cost(critical=4) and cost(high=30, exploited=1) > cost(high=30) == cost(high=99)
assert cost(critical=1, high=8) == 11      # audits from before

# A release has the fix only when the package's own record says so
record = {"affected": [
    {"package": {"name": "brotli"}, "ranges": [{"type": "SEMVER", "events": [{"introduced": "0"}, {"fixed": "1.1.1"}, {"fixed": "1.2.1"}]}]},
    {"package": {"name": "node"}, "ranges": [{"type": "SEMVER", "events": [{"fixed": "1.0.5"}]}]}]}
has = {v: threats.release_has_fix(record, "brotli", v) for v in ("1.0.9", "1.1.0", "1.1.1", "1.2.0", "1.2.1", "1.2.10")}
assert has == {"1.0.9": False, "1.1.0": False, "1.1.1": True, "1.2.0": False, "1.2.1": True, "1.2.10": True}, has
assert not threats.release_has_fix({}, "brotli", "9.9")

# The AI clears what it is sure of, but not alone what attackers use
audit.shutil.which = lambda _: "/bin/claude"
audit.ai_load, audit.ai_save = dict, lambda cache: None
audit.ai_ask = lambda payload: ([{"id": c["id"], "verdict": "fixed", "confidence": "high", "reason": "", "source": ""}
                                 for c in payload["cves"]], 0.0, "")
for said, version, left in ((record, "1.2.1", []), (record, "1.2.0", [USED]), ({}, "1.2.1", [USED])):
    audit.osv = lambda _, said=said: said
    item = {"name": "brotli", "pname": "brotli", "version": version, "derivation": "",
            "cves": threats.annotate([cve(USED, 9.8), cve(SEVERE, 9.8)]), "cleared": []}
    audit.ai_review([item], {}, {}, {}, [], lambda title: None)
    assert [c["id"] for c in item["cves"]] == left, (version, item["cves"])

# ... nor a patch only the AI vouches for
with tempfile.TemporaryDirectory() as root:
    (Path(root) / "etc").mkdir()
    (Path(root) / "etc/security-fixes.json").write_text(json.dumps({"fixes": [
        {"package": "a", "version": "1", "to": "2", "ai": [USED, MILD], "cves": [USED, SEVERE, MILD]}]}))
    audit.CONTAINED = Path(root) / "none"
    assert set(audit.built_fixes([root])[("a", "1")]) == {SEVERE, MILD}

# Looked for: severe ones, and the exploited one the AI calls fixed
verdict = {"ai": {"verdict": "fixed"}}
scan = {"items": [
    {"pname": "a", "version": "1", "cves": threats.annotate([cve(USED, 4.0, **verdict), cve(SEVERE, 9.0, **verdict), cve(MILD, 5.0)])},
    {"pname": "linux", "version": "7.3.9", "kernel": True, "fixedIn": "7.3.10", "cves": [cve(SEVERE, 9.0)]},
    {"pname": "zen-beta", "version": "1.27", "engine": "Firefox 162.0", "cves": [cve(SEVERE, 9.0)]}]}
assert {k: set(v) for k, v in fixes.open_cves(scan).items()} == {("a", "1"): {USED}}
way = lambda pending: {r["package"]: r["route"] for r in fixes.waiting(scan, pending)}  # noqa: E731
assert way({}) == way({"linux": "7.3.9"}) == {"linux": "wait", "zen-beta": "wait"}
assert way({"linux": "7.3.10"}) == way({"linux": "7.4"}) == {"linux": "next", "zen-beta": "wait"}
assert fixes.version_cves([("linux", "7.3.10"), ("zen-beta", "1.28")]) == {}

# The kernel: fixed in the last of the releases that are needed
event = lambda *f: {"affected": [{"ranges": [{"type": "ECOSYSTEM", "events": [{"fixed": x} for x in f]}]}]}  # noqa: E731
records = [{"id": "CVE-2026-1", **event("6.18.70", "7.3.10")}, {"id": "CVE-2026-2", **event("7.3.12", "7.4")}]
assert audit.kernel_item("7.3.9", records, {})["fixedIn"] == "7.3.12"
assert audit.kernel_item("7.3.9", [*records, {"id": "CVE-2026-3", **event()}], {})["fixedIn"] == ""
assert audit.kernel_item("7.3.9", [], {}) is None

# A broken download never replaces the good list
for name, raw in (("kev.json", b"<html>"), ("kev.json", b'{"vulnerabilities": []}'), ("epss.csv.gz", gzip.compress(b"x"))):
    try:
        threats.parse(name, raw)
    except ValueError:
        continue
    raise AssertionError(f"{name} accepted {raw[:20]}")
print("ok")

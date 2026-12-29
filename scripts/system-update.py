#!/usr/bin/env python3
"""System update behind the Update sheet, its bar chip and quick settings row.

  status            one JSON object for the shell (cheap: state files, the
                    last check and the system profiles).
  check             what an update would bring: resolves the flake inputs
                    into a scratch lock file, evaluates the system with it
                    as a dry run and counts the installed packages that
                    would get another version, plus the pending flatpak
                    apps. Never touches the repo; the evaluation (~20 s)
                    only runs when the inputs or the system changed.
  packages          every package of the installed system with its version, and
                    the version an update would bring (from the last check):
                    programs (installed by name), the libraries they need,
                    and the flatpak apps.
  run               the update itself; the shell starts it as the transient
                    user unit `system-update`, so it survives a shell
                    restart. Everything that takes long happens before the
                    password is needed: nix flake update -> build the new
                    system -> scan it for CVEs -> look for fixes of what is
                    still open and build them (security-fixes.py) -> build
                    it once more with the fixes. Then the root unit
                    system-update.service (password through polkit)
                    installs it, and flake.lock, security-fixes.json and
                    patches/ are committed and pushed. A failed or cancelled
                    run restores all three; a failed scan or fix never stops
                    the update. What is finished is kept for a day (Progress):
                    after a dismissed password, a shutdown or a crash the next
                    run goes on from there instead of starting over.
                    --fresh forgets all that and begins with the first step.
  start [--fresh]   `run` as that user unit. --fresh ends a run that is on
                    first.
  pause             stops the run where it is; the next one goes on from
                    there. Not while it asks for the password or installs.
  preview           what the waiting restart brings, against the system that
                    was booted: packages with a new version, vulnerabilities
                    fixed here, and the security score before and after.
                    `status` has the result as "restart". Only scans when no
                    audit knows the new system yet (~2 min).
  install           root side: ExecStart of system-update.service (from the
                    store copy, see system-update.nix). Builds the system
                    as the owner of /etc/nixos (unprivileged, through the
                    nix daemon) with live progress, diffs it against the
                    running one,
                    makes it the boot default (nix-env --set +
                    switch-to-configuration boot - never a live switch, see
                    README) and updates the flatpaks.

State: ~/.local/state/quickshell/system-update.json (user side, mirrors the
root progress while the install runs; Quickshell watches it) and
/run/system-update/status.json (root side).
Logs: journalctl --user -u system-update / journalctl -u system-update.
"""
import hashlib
import json
import os
import pwd
import re
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

NIXOS = Path("/etc/nixos")
LOCK = NIXOS / "flake.lock"
PROFILE = Path("/nix/var/nix/profiles/system")
if not PROFILE.is_symlink():     # a VM or live image: nothing is installed
    PROFILE = Path("/run/current-system")
ROOT_STATE = Path("/run/system-update/status.json")
USER_STATE = Path.home() / ".local/state/quickshell/system-update.json"
PROGRESS = USER_STATE.with_name("system-update-progress.json")   # finished steps of a run
PAUSE = USER_STATE.with_name("system-update-pause")   # this stop is a pause, not a shutdown
RESUME_FOR = 86400
CHECK_CACHE = Path.home() / ".cache/quickshell/update-check.json"
PREVIEW = Path.home() / ".cache/quickshell/restart-preview.json"
RUNNING = ("fetching", "evaluating", "building", "scanning", "fixing", "auth", "installing", "flatpak", "finishing")
PAUSABLE = ("fetching", "evaluating", "building", "scanning", "fixing")   # nothing is installed yet
UNIT = "system-update.service"      # of the user manager
SCRIPTS = Path(__file__).resolve().parent   # only the user side uses its siblings
FIXES, PATCHES = NIXOS / "security-fixes.json", NIXOS / "patches"

# nix --log-format internal-json: activity and result types
ACT_COPY_PATH, ACT_COPY_PATHS, ACT_BUILDS, ACT_BUILD = 100, 103, 104, 105
RES_BUILD_LOG_LINE, RES_PROGRESS = 101, 105


# ---------------------------------------------------------------- helpers
def now():
    return int(time.time())


def read_json(path):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return {}


def write_json(path, data):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(json.dumps(data))
    os.chmod(tmp, 0o644)
    tmp.replace(path)


def real(path):
    try:
        return os.path.realpath(path)
    except OSError:
        return ""


def store_name(path):
    """/nix/store/<hash>-hyprland-0.57.0.drv -> hyprland-0.57.0"""
    base = os.path.basename(path)
    base = base[33:] if len(base) > 33 and base[32] == "-" else base
    return base[:-4] if base.endswith(".drv") else base


def system_rev(path):
    """nixpkgs revision and date baked into a system's name:
    nixos-system-nixos-26.11.20261101.0bb2eed -> ("0bb2eed", epoch of 2026-11-01)"""
    m = re.search(r"\.(\d{8})\.([0-9a-f]{7})$", os.path.basename(path))
    if not m:
        return "", 0
    return m.group(2), int(time.mktime(time.strptime(m.group(1), "%Y%m%d")))


def nixpkgs_lock():
    try:
        node = json.loads(LOCK.read_text())["nodes"]["nixpkgs"]["locked"]
        return node.get("rev", ""), int(node.get("lastModified", 0))
    except (OSError, KeyError, ValueError):
        return "", 0


# ---------------------------------------------------------------- status
def last_ok(st):
    if st.get("lastOk"):
        return st["lastOk"]
    if st.get("result") in ("ok", "uptodate"):   # state from before lastOk
        return st.get("finished", 0)
    try:
        return int(PROFILE.lstat().st_mtime)     # never ran here
    except OSError:
        return 0


def status():
    st = read_json(USER_STATE)
    check = read_json(CHECK_CACHE)
    current, profile = real("/run/current-system"), real(PROFILE)
    # Age and "update available" refer to what is installed (the boot
    # default), not to a flake.lock that may be ahead of it
    rev, modified = system_rev(profile)

    # A rebuild by hand keeps the last answer until the next check, a system
    # on another nixpkgs makes it worthless
    known = bool(rev) and check.get("rev") == rev
    packages, apps = len(check.get("packages", [])), len(check.get("flatpaks", []))

    phase = st.get("phase", "")
    result, stopped = st.get("result", ""), st.get("stopped", "")
    # A run that stopped writing its heartbeat died (killed, crashed)
    if phase in RUNNING and now() - st.get("beat", 0) > 60:
        phase, stopped, result = "", phase, "interrupted"
    # Stopped on the way: where the next run goes on
    resume = ""
    if phase not in RUNNING and result in ("cancelled", "interrupted", "paused") and now() - st.get("beat", 0) < RESUME_FOR:
        try:
            resume = stopped if PROFILE.lstat().st_mtime < st.get("started", 0) else ""
        except OSError:
            pass
    summary = st.get("summary") or {}
    # A failure stays visible until the next successful install, at most a day
    if result == "failed":
        try:
            installed = PROFILE.lstat().st_mtime
        except OSError:
            installed = 0
        if st.get("finished", 0) < installed or now() - st.get("finished", 0) > 86400:
            result = ""

    pending = bool(current and profile and current != profile)
    preview_ = read_json(PREVIEW) if pending else {}
    return {
        # When an update last went through (also one that found nothing) and
        # when one was last tried: the weekly automatic run goes by these
        "lastOk": last_ok(st),
        "lastTry": st.get("started", 0),
        "running": phase in RUNNING,
        "phase": phase if phase in RUNNING else "",
        "builds": st.get("builds", [0, 0]),
        "subs": st.get("subs", [0, 0]),
        "item": st.get("item", ""),
        "step": st.get("step", [0, 0]),
        "result": result,
        "resume": resume,
        "message": st.get("message", ""),
        "finished": st.get("finished", 0),
        # Installed (profile) but not running yet -> restart to finish
        "system": current,
        "restartPending": pending,
        # What that brings (preview); null until it is known
        "restart": preview_ if preview_.get("to") == profile and preview_.get("from") == real("/run/booted-system") else None,
        # The last run's summary belongs to the system waiting for a restart
        "summary": summary if summary.get("system", profile) == profile else {},
        "rev": rev,
        "revDate": modified,
        "available": packages + apps > 0 if known else None,
        "packages": packages if known else 0,
        "apps": apps if known else 0,
        "checked": check.get("checked", 0) if known else 0,
        "stale": check.get("system") != profile,
        "hasLog": bool(st),
    }


# ---------------------------------------------------------------- check
def split_name(path):
    """/nix/store/<hash>-gh-2.108.0_fish-completions -> ("gh", "2.108.0").
    Like nix, the version starts at the first dash before a digit; output
    and helper suffixes (-bin, -modules-shrunk, _fish-completions) go."""
    m = re.match(r"(.+?)-(\d.*)$", store_name(path))
    return (m.group(1), re.sub(r"[_-][a-z][a-z_-]*$", "", m.group(2))) if m else ("", "")


def version_key(version):
    return [(1, int(p), "") if p.isdigit() else (0, 0, p) for p in re.findall(r"\d+|[a-z]+", version)]


def pending_packages(dry_run, installed):
    """[(name, before, after)] from the paths a dry run would build or fetch.
    Those include build-only dependencies, so just names count that are
    installed, and only with a newer version than the installed ones."""
    before, after = {}, {}
    for path in installed:
        name, version = split_name(path)
        before.setdefault(name, set()).add(version)
    for line in dry_run.splitlines():
        if line.startswith("  /nix/store/"):
            name, version = split_name(line.strip())
            after.setdefault(name, set()).add(version)
    out = []
    for name in sorted(after.keys() & before.keys() - {""}):
        old, new = (max(v[name], key=version_key) for v in (before, after))
        if not name.startswith(("nixos-system-", "initrd-")) and version_key(new) > version_key(old):
            out.append((name, old, new))
    return out


def check():
    """Refresh CHECK_CACHE; offline or with a broken config the old one stays."""
    if status()["running"]:
        return
    cache, system = read_json(CHECK_CACHE), real(PROFILE)
    with tempfile.TemporaryDirectory() as tmp:
        lock = Path(tmp) / "flake.lock"
        r = subprocess.run(["nix", "flake", "update", "--flake", str(NIXOS), "--output-lock-file", str(lock)],
                           capture_output=True, text=True, timeout=300)
        if r.returncode != 0 or not lock.exists():
            print(r.stderr, file=sys.stderr)
            return
        key = hashlib.sha256(lock.read_bytes() + system.encode()).hexdigest()
        pending = cache.get("packages", [])
        if key != cache.get("key"):
            if lock.read_bytes() == LOCK.read_bytes() and system_rev(system)[0] == nixpkgs_lock()[0][:7]:
                pending = []
            else:
                r = subprocess.run(
                    ["nice", "-n", "19", "nix", "build", "--dry-run", "--no-link", "--no-write-lock-file",
                     "--reference-lock-file", str(lock), system_target()],
                    capture_output=True, text=True, timeout=600)
                if r.returncode != 0:
                    print(r.stderr, file=sys.stderr)
                    return
                pending = pending_packages(r.stderr, store_query("--requisites", system))
    installed = flatpak_apps("list")
    # A new build can carry the same version
    apps = [(ref, *installed[ref], version if version != installed[ref][1] else "new build")
            for ref, (_, version) in flatpak_apps("remote-ls", "--updates").items() if ref in installed]
    # An update that ran meanwhile knows better
    if real(PROFILE) == system and not status()["running"]:
        save_check(key, system, pending, apps)


def save_check(key, system, pending, apps):
    write_json(CHECK_CACHE, {"key": key, "system": system, "rev": system_rev(system)[0],
                             "packages": pending, "flatpaks": apps, "checked": now()})


# ---------------------------------------------------------------- packages
def store_query(*args):
    return subprocess.run(["nix-store", "--query", *args],
                          capture_output=True, text=True, check=True).stdout.split()


def flatpak_apps(*args):
    """{ref: (name, version)} of the installed (list) or pending (remote-ls) apps"""
    try:
        out = subprocess.run(["flatpak", *args, "--system", "--app", "--columns=ref,name,version"],
                             capture_output=True, text=True, timeout=60).stdout
    except (OSError, subprocess.TimeoutExpired):
        return {}
    rows = [line.split("\t") for line in out.splitlines() if line.count("\t") == 2]
    # `list` prints refs without the leading app/
    return {ref.strip().removeprefix("app/"): (name.strip(), version.strip()) for ref, name, version in rows}


def packages():
    """[{name, version, to, kind}], kind = program | library | flatpak; "to"
    is the version an update would bring, "" without one"""
    system, cached = real(PROFILE), read_json(CHECK_CACHE)
    known = cached.get("rev") == system_rev(system)[0]
    pending = {name: to for name, _, to in cached.get("packages", [])} if known else {}
    paths = store_query("--requisites", system)
    # Programs: what the system-wide and the user's environment link directly
    environments = [p for p in paths if store_name(p) in ("system-path", "home-manager-path")]
    direct = {split_name(p)[0] for p in store_query("--references", *environments)}
    # A package built here keeps its old name (security-fixes-lib.nix)
    built = {(f["package"], f["version"]): f for f in read_json(f"{system}/etc/security-fixes.json").get("fixes", [])}
    fixed, versions = {}, {}
    for path in paths:
        name, version = split_name(path)
        if fix := built.get((name, version)):
            version = fix["to"] or version
            fixed[name] = len(fix["cves"])
        # Single files are units, scripts and patches, not packages
        if name and not name.startswith(("nixos-system-", "initrd-")) and os.path.isdir(path):
            versions.setdefault(name, set()).add(version)
    out = [{"name": name, "version": max(found, key=version_key), "to": pending.get(name, ""),
            "kind": "program" if name in direct else "library", "fixes": fixed.get(name, 0)}
           for name, found in versions.items()]
    apps = {ref: to for ref, _, _, to in cached.get("flatpaks", [])} if known else {}
    for ref, (name, version) in flatpak_apps("list").items():
        out.append({"name": name, "version": version, "to": apps.get(ref, ""), "kind": "flatpak", "fixes": 0})
    return sorted(out, key=lambda p: p["name"].lower())


# ---------------------------------------------------------------- run (user)
def notify(title, body, urgency="normal"):
    subprocess.run(["notify-send", "-a", "Software Update", "-u", urgency,
                    "-i", "system-software-update", title, body],
                   capture_output=True, timeout=10)


def flatpak_updates():
    """Pending system flatpak updates as refs (app/... and runtime/...)"""
    try:
        out = subprocess.run(
            ["flatpak", "remote-ls", "--updates", "--system", "--columns=ref"],
            capture_output=True, text=True, timeout=60).stdout
    except (OSError, subprocess.TimeoutExpired):
        return []
    return sorted({line.strip() for line in out.splitlines() if "/" in line})


def summary_line(s):
    parts = []
    if s.get("updated"):
        parts.append(f"{s['updated']} package{'s' if s['updated'] != 1 else ''} updated")
    parts += s.get("highlights", [])
    if s.get("fixed"):
        parts.append(f"{s['fixed']} vulnerabilit{'ies' if s['fixed'] != 1 else 'y'} fixed")
    if s.get("flatpaks"):
        parts.append(f"{s['flatpaks']} app{'s' if s['flatpaks'] != 1 else ''}")
    return "  ·  ".join(parts)


class Repo:
    """The files an update changes in /etc/nixos, to put them back"""

    def __init__(self):
        self.files = self.read()

    @staticmethod
    def read():
        return {f: f.read_bytes() for f in (LOCK, FIXES, *sorted(PATCHES.glob("*.patch"))) if f.exists()}

    def changed(self):
        now_ = self.read()
        return sorted(str(f.relative_to(NIXOS)) for f in now_.keys() | self.files.keys()
                      if now_.get(f) != self.files.get(f))

    def restore(self):
        if not self.changed():
            return
        for f in self.read().keys() - self.files.keys():
            f.unlink()
            subprocess.run(["git", "-C", str(NIXOS), "reset", "-q", "--", str(f)], capture_output=True)
        for f, data in self.files.items():
            if not f.exists() or f.read_bytes() != data:
                f.write_bytes(data)
        print("restored the previous flake.lock and fixes", flush=True)


class Progress:
    """What a run has finished so far, so the next one can go on after an
    interruption: the new flake.lock, the built system, the scan, the fixes.
    The finished system is always put together again from these, so a change
    of the configuration in between is not lost."""

    def __init__(self):
        self.data = self.leftover = read_json(PROGRESS)
        # Good for a day, and only on the system it was made for
        if now() - self.data.get("time", 0) > RESUME_FOR or self.data.get("base") != real(PROFILE):
            self.clear()

    def get(self, key):
        return self.data.get(key)

    def keep(self, **kw):
        self.data.update(kw, time=self.data.get("time") or now(), base=real(PROFILE))
        write_json(PROGRESS, self.data)

    def root(self, name, path):
        """Safe from the garbage collection while it waits"""
        subprocess.run(["nix-store", "--add-root", str(PROGRESS.with_name(f"system-update-{name}")), "-r", path],
                       capture_output=True)

    def clear(self):
        self.data = {}
        for f in (PROGRESS, *PROGRESS.parent.glob("system-update-gc-*")):
            f.unlink(missing_ok=True)

    @staticmethod
    def pack(files):
        return {str(f.relative_to(NIXOS)): data.decode("latin-1") for f, data in files.items()}

    @staticmethod
    def unpack(files):
        for rel, text in files.items():
            (NIXOS / rel).parent.mkdir(exist_ok=True)
            (NIXOS / rel).write_bytes(text.encode("latin-1"))
        patches = [rel for rel in files if rel.startswith("patches/")]
        if patches:
            subprocess.run(["git", "-C", str(NIXOS), "add", "-N", "--", *patches], capture_output=True)

    def tidy(self):
        """A run that was killed could not put the repo back"""
        old = self.leftover
        if old.get("dirty") and old.get("lock") and LOCK.read_bytes() == old["lock"].encode("latin-1"):
            before = old.get("before", {})
            for f in PATCHES.glob("*.patch"):
                if str(f.relative_to(NIXOS)) not in before:
                    f.unlink()
                    subprocess.run(["git", "-C", str(NIXOS), "reset", "-q", "--", str(f)], capture_output=True)
            self.unpack(before)
            print("restored the files of an interrupted run", flush=True)


stopping = threading.Event()        # nobody else writes the state anymore


def run(fresh=False):
    PAUSE.unlink(missing_ok=True)
    progress = Progress()
    progress.tidy()
    if fresh:
        progress.clear()
    repo = Repo()

    def stop(*_):
        """Pause, logout, shutdown. Ends the process right here: an exception
        would wait for the threads of a search, or get caught on the way"""
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        stopping.set()
        time.sleep(0.1)
        repo.restore()
        if progress.data:
            progress.keep(dirty=False)
        st = read_json(USER_STATE)
        st.update(phase="", stopped=st.get("phase", ""), message="", finished=now(), beat=now(),
                  result="paused" if PAUSE.exists() else "interrupted")
        write_json(USER_STATE, st)
        PAUSE.unlink(missing_ok=True)
        print(st["result"] + ", the next run goes on from here", flush=True)
        os._exit(0 if st["result"] == "paused" else 1)
    signal.signal(signal.SIGTERM, stop)
    try:
        return update(repo, progress)
    except Exception as e:  # noqa: BLE001 - report anything, then re-raise
        repo.restore()
        progress.clear()
        st = read_json(USER_STATE)
        st.update(phase="", result="failed", message=f"{type(e).__name__}: {e}", finished=now())
        write_json(USER_STATE, st)
        raise


def user_unit(*args):
    return subprocess.run(["systemctl", "--user", *args], capture_output=True, text=True).stdout.strip()


def pause():
    """-> whether the run is over"""
    st = status()
    if st["running"] and st["phase"] not in PAUSABLE:
        print(f"not while it is {st['phase']}", file=sys.stderr)
        return False
    if st["running"]:
        PAUSE.touch()
        user_unit("stop", UNIT)       # returns once it is down
        PAUSE.unlink(missing_ok=True)
    return True


def start(fresh=False):
    if status()["running"] and not (fresh and pause()):
        return 1
    # A transient unit is only free again when the old one is collected
    for _ in range(50):
        if user_unit("show", "--property=LoadState", "--value", UNIT) == "not-found":
            break
        time.sleep(0.1)
    return subprocess.run(["systemd-run", "--user", f"--unit={UNIT}", "--collect", "--quiet",
                           "--description=Software update", sys.executable, str(Path(__file__).resolve()), "run",
                           *(["--fresh"] if fresh else [])]).returncode


# ---------------------------------------------------------------- what a restart brings
def load_module(file):
    import importlib.util
    spec = importlib.util.spec_from_file_location(file.replace("-", "_"), SCRIPTS / f"{file}.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def built_fixes(system):
    return read_json(f"{system}/etc/security-fixes.json").get("fixes", [])


def preview():
    old, new = real("/run/booted-system"), real(PROFILE)
    if new in (old, real("/run/current-system")):
        return
    data = read_json(PREVIEW)
    if data.get("from") != old or data.get("to") != new:
        # Packages with another version, and the ones that keep it on paper
        # but were built here with fixes (security-fixes-lib.nix)
        packages = [{"name": n, "version": a, "to": b, "fixes": 0} for n, a, b in closure_changes(old, new)
                    if a and b and not n.startswith("nixos-system-")]
        before = {(f["package"], f["version"]): f for f in built_fixes(old)}
        fixed = set()
        for f in built_fixes(new):
            same = before.get((f["package"], f["version"]))
            if same and same["to"] == f["to"] and same["cves"] == f["cves"]:
                continue
            gained = set(f["cves"]) - set(same["cves"] if same else ())
            fixed |= gained
            packages.append({"name": f["package"], "version": f["version"], "to": f["to"] or "patched", "fixes": len(gained)})
        data = {"from": old, "to": new, "packages": packages, "updated": len(packages), "fixed": len(fixed),
                "before": None, "after": None}
        write_json(PREVIEW, data)
    if data["after"] is not None:
        return
    audit = load_module("security-audit")
    audits = audit.stored()
    if not audits:
        return
    score = {a.get("system"): a["score"] for a in reversed(audits)}     # the newest of each
    data["before"] = score.get(old, audits[0]["score"])
    after = score.get(new)
    if after is None:
        # The same packages under another configuration
        after = next((points for system, points in score.items() if system and os.path.exists(system)
                      and built_fixes(system) == built_fixes(new) and not closure_changes(system, new)), None)
    if after is None:
        summary = read_json(USER_STATE).get("summary") or {}
        if summary.get("system") == new:
            after = summary.get("security", {}).get("score")
    if after is None:
        with load_module("jobs").Job("audit", "Checking the new system") as job:
            scan = scan_system(new, lambda item, step: job.update(item, *step))
        after = audit.forecast(scan, {}).get("score") if scan else None
    data["after"] = after
    write_json(PREVIEW, data)


def scan_system(system, save):
    """CVE scan of a built system -> its result, None when it failed"""
    proc = subprocess.Popen([sys.executable, str(SCRIPTS / "security-audit.py"), "cves", system],
                            stdout=subprocess.PIPE, text=True)
    done = None
    for line in proc.stdout:
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if "done" in ev:
            done = ev["done"]
            print(ev.get("summary", ""), flush=True)
        else:
            print(ev["check"], flush=True)
            save(item=ev["check"], step=[ev["progress"], ev["total"]])
    proc.wait()
    return done


def secure(system, save, kept):
    """Looks for fixes of what is still open in the new system and records
    them -> (number of CVEs they fix, the security score to expect), number
    None when scan or search failed (the fixes of the last update then stay
    as they are)"""
    try:
        save(phase="scanning", item="", step=[0, 3])
        scan = kept.get("scan") or scan_system(system, save)
        if scan is None:
            print("CVE scan failed, no new fixes this time", flush=True)
            return None, {}
        kept.keep(scan=scan)
        save(phase="fixing", item="", step=[0, 0])
        mod = load_module("security-fixes")

        def progress(item, done, total):
            print(item + (f" ({done} of {total} built)" if total else ""), flush=True)
            save(item=item, step=[done, total])
        routes = mod.build_fixes(scan, system, progress)
        for r in routes:
            print(f"{r['package']} {r['version']}: "
                  + (f"{len(r['fixed'])} fixed ({'; '.join(r['origin'][:3]) or 'the installed version has the fix'})" if r["fixed"] else "no fix")
                  + "".join(f", {len(x['cves'])} open: {x['why']}" for x in r["left"]), flush=True)
        # The same CVE in two versions of a package is one vulnerability
        count = len({c for r in routes if r["route"] == "build" for c in r["fixed"]})
        return count, mod.audit_module().forecast(scan, {(r["package"], r["version"]): r["fixed"] for r in routes})
    except Exception as e:  # noqa: BLE001 - never in the way of the update
        print(f"looking for security fixes failed: {type(e).__name__}: {e}", flush=True)
        return None, {}


def update(repo, kept):
    started = now()
    st = {"phase": "fetching", "started": started, "beat": started, "result": "", "message": "", "stopped": "",
          "lastOk": last_ok(read_json(USER_STATE))}
    lock, over = threading.Lock(), threading.Event()

    written = [0.0]

    def save(**kw):
        with lock:
            if stopping.is_set():
                return
            # nix reports far more often than anyone can look
            quiet = kw.get("phase", st["phase"]) == st["phase"] and time.time() - written[0] < 0.25
            st.update(kw, beat=now())
            if not quiet:
                written[0] = time.time()
                write_json(USER_STATE, st)

    def beat():
        # Builds and searches can be silent for minutes; the shell takes a
        # run without a sign of life for dead
        while not over.wait(10):
            save()

    def finish(result, message="", summary=None):
        over.set()
        if result in ("ok", "uptodate"):
            st["lastOk"] = now()
            save_check("", real(PROFILE), [], [])   # nothing left to update
            kept.clear()
        elif kept.data:
            kept.keep(dirty=False)
        save(stopped=st["phase"], phase="", result=result, message=message, summary=summary or {}, finished=now(), item="")
        print(f"result: {result} {message}".strip(), flush=True)

    def fail(message, again=False):
        """`again`: what is finished is good for another try"""
        repo.restore()
        if not again:
            kept.clear()
        finish("failed", message)
        notify("Update failed", message, "critical")
        return 1

    save()
    threading.Thread(target=beat, daemon=True).start()
    # polkit asks for the password before systemd even looks the unit up,
    # so a missing root unit (not rebuilt yet) must be caught up front
    load = subprocess.run(["systemctl", "show", "--property=LoadState", "--value",
                           "system-update.service"], capture_output=True, text=True).stdout.strip()
    if load != "loaded":
        finish("failed", "Rebuild once to set up updates (system-update.service)")
        return 1
    before = Progress.pack(repo.files)
    if lock_text := kept.get("lock"):
        print("going on with the interrupted update", flush=True)
        kept.keep(dirty=True, before=before)
        Progress.unpack({"flake.lock": lock_text})
    else:
        print(f"nix flake update in {NIXOS}", flush=True)
        r = subprocess.run(["nix", "flake", "update", "--flake", str(NIXOS)],
                           capture_output=True, text=True)
        sys.stdout.write(r.stderr)
        sys.stdout.flush()
        if r.returncode != 0:
            err = [line for line in r.stderr.splitlines() if "error" in line.lower()]
            return fail(err[-1].strip() if err else "nix flake update failed")
        kept.keep(dirty=True, before=before, lock=LOCK.read_bytes().decode("latin-1"))

    # The new system as nixpkgs has it, then what security needs on top
    save(phase="evaluating")
    plain = kept.get("plain")
    if not plain or not os.path.exists(plain):
        plain, error = nix_build(["--impure", "--expr", plain_system()], save)
        if error:
            return fail(error)
        kept.root("gc-plain", plain)
        kept.keep(plain=plain)
    if kept.get("fixes") is not None:
        for f in PATCHES.glob("*.patch"):
            f.unlink()
        Progress.unpack(kept.get("fixes"))
        fixed, expected = kept.get("fixed"), kept.get("expected")
    else:
        fixed, expected = secure(plain, save, kept)
        if fixed is not None:
            kept.keep(fixed=fixed, expected=expected,
                      fixes={k: v for k, v in Progress.pack(Repo.read()).items() if k != "flake.lock"})
    save(phase="fixing", item="Putting the system together")
    system, error = nix_build(["--no-write-lock-file", system_target()], lambda **kw: None)
    if error and read_json(FIXES).get("fixes"):
        print(f"the system does not build with the fixes ({error}), going on without them", flush=True)
        fixed, expected = 0, {}
        for f in read_json(FIXES)["fixes"]:
            for rel in f["patches"]:
                (NIXOS / rel).unlink(missing_ok=True)
                subprocess.run(["git", "-C", str(NIXOS), "reset", "-q", "--", rel], capture_output=True)
        write_json(FIXES, {"fixes": []})
        system, error = nix_build(["--no-write-lock-file", system_target()], lambda **kw: None)
    if error:
        return fail(error)
    kept.root("gc-system", system)

    def commit(summary):
        """Commits what changed, and pushes it if the repo has a remote
        -> False if the push failed"""
        files = repo.changed()
        if not files:
            return True
        if "flake.lock" in files:
            msg = f"Update flake inputs\n\nnixpkgs {nixpkgs_lock()[0][:7]}"
            if summary_line(summary):
                msg += f": {summary_line(summary).replace('  ·  ', ', ')}"
        else:
            msg = "Update security fixes"
        if names := [f"{f['package']} {f['to'] or f['version'] + ' (patched)'}: {len(f['cves'])} CVEs"
                     for f in read_json(FIXES).get("fixes", [])]:
            msg += "\n\nBuilt here until nixpkgs has them:\n" + "\n".join(f"- {n}" for n in names)
        subprocess.run(["git", "-C", str(NIXOS), "commit", "-m", msg, "--", *files])
        if not subprocess.run(["git", "-C", str(NIXOS), "remote"], capture_output=True, text=True).stdout.strip():
            return True
        env = dict(os.environ, GIT_SSH_COMMAND="ssh -o BatchMode=yes")
        try:
            return subprocess.run(["git", "-C", str(NIXOS), "push"], env=env, timeout=90).returncode == 0
        except subprocess.TimeoutExpired:
            return False

    # Exactly what is installed already, and no flatpak waits: done without
    # asking for the password
    if system == real(PROFILE) and not flatpak_updates():
        commit({})
        finish("uptodate")
        return 0

    # The root unit asks for the password (polkit agent) and blocks until
    # the install is done; mirror its progress into the user state meanwhile
    save(phase="auth", item="")
    proc = subprocess.Popen(["systemctl", "start", "system-update.service"],
                            stderr=subprocess.PIPE, text=True)
    root = {}
    while proc.poll() is None:
        time.sleep(0.4)
        root = read_json(ROOT_STATE)
        if root.get("started", 0) >= started and root.get("phase") in RUNNING:
            # Everything is built: its evaluation is part of the install
            phase = "installing" if root["phase"] in ("evaluating", "building") else root["phase"]
            save(phase=phase, item=root.get("item", ""))
        else:
            save()
    err = proc.stderr.read().strip()
    root = read_json(ROOT_STATE)
    fresh = root.get("started", 0) >= started

    if proc.returncode != 0:
        if fresh and root.get("result") == "failed":
            return fail(root.get("message", "install failed"), again=True)
        # Password dialog dismissed: back to where we were, no fuss
        repo.restore()
        print(err, flush=True)
        finish("cancelled")
        return 1

    summary = root.get("summary", {}) if fresh else {}
    if fixed:
        summary["fixed"] = fixed
    if expected:
        summary["security"] = expected   # shown until the restart brings a real audit
    save(phase="finishing", item="")
    if not commit(summary):
        summary["unpushed"] = True

    if fresh and root.get("result") == "uptodate":
        finish("uptodate")
        return 0
    finish("ok", summary=summary)
    line = summary_line(summary) or "New system installed"
    if summary.get("unpushed"):
        line += "\nThe changes in /etc/nixos are committed but not pushed."
    if real(PROFILE) != real("/run/current-system"):
        notify("Update installed", f"{line}\nRestart to finish.")
    else:
        notify("Apps updated", line)
    return 0


# ---------------------------------------------------------------- install (root)
def closure_changes(old, new):
    """nix store diff-closures -> [(name, before, after)], "" = not there"""
    out = subprocess.run(["nix", "store", "diff-closures", old, new],
                         capture_output=True, text=True).stdout
    out = re.sub(r"\x1b\[[0-9;]*m", "", out)
    changes = []
    for line in out.splitlines():
        name, _, rest = line.partition(": ")
        rest = re.sub(r",?\s*[+-]?[\d.]+ [KMGT]?i?B$", "", rest.strip())
        if "→" not in rest:
            continue   # size change only
        before, after = (side.strip() for side in rest.split("→", 1))
        changes.append((name, "" if before == "∅" else before, "" if after == "∅" else after))
    return changes


def diff_closures(old, new):
    """(updated, added, removed, highlights) between two systems"""
    updated, added, removed, versions = 0, 0, 0, {}
    for name, before, after in closure_changes(old, new):
        if not before:
            added += 1
        elif not after:
            removed += 1
        else:
            updated += 1
            versions[name] = after.split(", ")[-1]
    highlights = []
    for pkg, label in (("linux", "Linux"), ("hyprland", "Hyprland"), ("quickshell", "Quickshell")):
        if pkg in versions:
            highlights.append(f"{label} {versions[pkg]}")
    return updated, added, removed, highlights


def system_target():
    return f"{NIXOS}#nixosConfigurations.{socket.gethostname()}.config.system.build.toplevel"


def plain_system():
    """Nix expression of the system without the fixes built here"""
    return (f'((builtins.getFlake "git+file://{NIXOS}").nixosConfigurations.{socket.gethostname()}.extendModules '
            "{ modules = [ { security.builtFixes.enable = false; } ]; }).config.system.build.toplevel")


def as_repo_owner():
    """Popen arguments that run a command as the owner of /etc/nixos.
    libgit2 (inside nix) refuses a repository that belongs to another user
    - `sudo nixos-rebuild` only gets through because of SUDO_UID - and the
    evaluation of a user-owned config does not need root anyway."""
    owner = os.stat(NIXOS).st_uid
    if os.geteuid() != 0 or owner == 0:
        return {}
    pw = pwd.getpwuid(owner)
    return {
        "user": pw.pw_uid, "group": pw.pw_gid,
        "extra_groups": os.getgrouplist(pw.pw_name, pw.pw_gid),
        "cwd": pw.pw_dir,
        "env": {"HOME": pw.pw_dir, "USER": pw.pw_name, "LOGNAME": pw.pw_name,
                "PATH": os.environ.get("PATH", "")},
    }


def nix_build(args, save, owner=None):
    """nix build with its progress reported to save() -> (store path, error)"""
    proc = subprocess.Popen(
        ["nix", "build", "--log-format", "internal-json", "--no-link", "--print-out-paths", *args],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, **(owner or {}))
    errors = []
    # nix runs one build loop per realisation (several when evaluation
    # needs a build, e.g. replaceDependencies), each with its own aggregate
    # "builds" and "substitutions" activity: sum them, finished ones keep
    # their final count, so the totals never run backwards
    kinds, counts = {}, {}   # activity id -> "builds" | "subs", id -> [done, expected]
    for line in proc.stderr:
        if not line.startswith("@nix "):
            print(line, end="", flush=True)
            continue
        try:
            ev = json.loads(line[5:])
        except ValueError:
            continue
        action, typ = ev.get("action"), ev.get("type")
        if action == "start" and typ in (ACT_BUILDS, ACT_COPY_PATHS):
            kinds[ev["id"]] = "builds" if typ == ACT_BUILDS else "subs"
        elif action == "start" and typ in (ACT_BUILD, ACT_COPY_PATH) and ev.get("fields"):
            save(item=store_name(ev["fields"][0]))
            if ev.get("text"):
                print(ev["text"], flush=True)
        elif action == "result" and typ == RES_PROGRESS:
            # The two aggregate activities carry [done, expected, running, failed]
            ev_id = ev.get("id")
            if ev_id in kinds:
                counts[ev_id] = ev["fields"][:2]
                key = kinds[ev_id]
                total = [sum(counts[i][n] for i in counts if kinds[i] == key) for n in (0, 1)]
                save(phase="building", **{key: total})
        elif action == "result" and typ == RES_BUILD_LOG_LINE:
            print("  " + str((ev.get("fields") or [""])[0]), flush=True)
        elif action == "msg":
            msg = re.sub(r"\x1b\[[0-9;]*m", "", ev.get("msg", ""))
            print(msg, flush=True)
            if ev.get("level", 3) == 0:
                errors.append(msg)
    out = proc.stdout.read().strip()
    if proc.wait() != 0 or not out.startswith("/nix/store/"):
        # Eval errors end with the actual "error: ..." line under a trace
        found = re.findall(r"^\s*error: (.+)$", "\n".join(errors), re.M)
        return "", found[-1].strip() if found else "build failed"
    return out, ""


def install():
    started = now()
    st = {"phase": "evaluating", "started": started, "builds": [0, 0], "subs": [0, 0],
          "item": "", "result": "", "message": ""}
    last = [0.0]

    def save(force=False, **kw):
        st.update(kw)
        if force or time.time() - last[0] > 0.25:
            last[0] = time.time()
            write_json(ROOT_STATE, st)

    def fail(message):
        save(True, phase="", result="failed", message=message[:300])
        print(f"failed: {message}", flush=True)
        return 1

    save(True)
    refs = flatpak_updates()
    target = system_target()
    owner = as_repo_owner()
    print(f"building {target} as {pwd.getpwuid(owner.get('user', os.geteuid())).pw_name}", flush=True)
    # --no-write-lock-file: the build never touches flake.lock
    out, error = nix_build(["--no-write-lock-file", target], save, owner)
    if error:
        return fail(error)

    summary = {"system": out, "updated": 0, "added": 0, "removed": 0, "highlights": [], "flatpaks": 0}
    changed = real(PROFILE) != out
    if changed:
        summary["updated"], summary["added"], summary["removed"], summary["highlights"] = \
            diff_closures(real("/run/current-system"), out)
        save(True, phase="installing", item="")
        print(f"installing {out} as the boot default", flush=True)
        for cmd in (["nix-env", "--profile", str(PROFILE), "--set", out],
                    [f"{out}/bin/switch-to-configuration", "boot"]):
            if subprocess.run(cmd).returncode != 0:
                return fail(f"{os.path.basename(cmd[0])} failed")

    flatpaks_done = False
    if refs:
        apps = [r for r in refs if r.startswith("app/")]
        save(True, phase="flatpak", item=", ".join(r.split("/")[1].split(".")[-1] for r in apps))
        print("flatpak update: " + ", ".join(refs), flush=True)
        if subprocess.run(["flatpak", "update", "-y", "--noninteractive", "--system"]).returncode == 0:
            flatpaks_done = True
            summary["flatpaks"] = len(apps)   # runtimes are not worth a mention
        else:
            print("flatpak update failed (the system update is installed)", flush=True)

    result = "ok" if changed or flatpaks_done else "uptodate"
    save(True, phase="", result=result, summary=summary, item="")
    print(f"done: {result} {summary}", flush=True)
    return 0


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "status":
        print(json.dumps(status()))
    elif cmd == "check":
        check()
    elif cmd == "packages":
        print(json.dumps(packages()))
    elif cmd == "run":
        sys.exit(run("--fresh" in sys.argv))
    elif cmd == "start":
        sys.exit(start("--fresh" in sys.argv))
    elif cmd == "pause":
        sys.exit(0 if pause() else 1)
    elif cmd == "preview":
        preview()
    elif cmd == "install":
        sys.exit(install())
    else:
        sys.exit(f"usage: {sys.argv[0]} status | check | packages | run | start | pause | preview | install")

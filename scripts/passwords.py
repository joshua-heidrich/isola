#!/usr/bin/env python3
"""Google passwords for the bar's Passwords island - via Chrome's local store.

Chrome keeps the passwords synced from the Google account in the profile's
"Login Data" SQLite file, each password AES-128-CBC encrypted (prefix "v11")
with a key derived from the "Chrome Safe Storage" secret in the GNOME
keyring. This helper reads a copy of that file; nothing is written back
(changes happen in Chrome / passwords.google.com and sync down within
seconds). Read-only by design.

Usage:
  passwords.py list            JSON [{id, host, user, used}] - no secrets
  passwords.py copy <id>       password to the clipboard, cleared after 30 s;
                               the cliphist watcher is paused meanwhile so the
                               password never lands in the clipboard history
  passwords.py copy-user <id>  username to the clipboard
  passwords.py show <id>       print the password (island reveal)
Exit 3 = keyring secret not available (locked / Chrome never stored one).
"""

import hashlib
import json
import os
import shutil
import sqlite3
import subprocess
import sys
import tempfile
from pathlib import Path
from urllib.parse import urlsplit

PROFILE = Path.home() / ".config/google-chrome/Default"
CLEAR_AFTER = 30  # seconds until the copied password leaves the clipboard
CLIPHIST_UNIT = "cliphist-text.service"


def snapshot_db() -> sqlite3.Connection:
    # Chrome holds the file locked while it runs: work on a private copy
    src = PROFILE / "Login Data"
    if not src.exists():
        sys.exit("no Chrome profile / Login Data")
    tmp = Path(tempfile.mkdtemp(prefix="pw-")) / "login.db"
    shutil.copy2(src, tmp)
    os.chmod(tmp, 0o600)
    db = sqlite3.connect(f"file:{tmp}?mode=ro&immutable=1", uri=True)
    # Unlinked immediately: the open handle keeps it readable
    tmp.unlink()
    tmp.parent.rmdir()
    return db


def host_of(origin: str, realm: str) -> str:
    # Android app credentials arrive as android://<cert hash>@<package>/
    src = origin or realm
    if src.startswith("android://"):
        pkg = src.split("@", 1)[-1].rstrip("/")
        parts = pkg.split(".")
        return (parts[1] if len(parts) > 1 else pkg) + "  ·  app"
    h = urlsplit(src).hostname or realm or origin
    return h[4:] if h.startswith("www.") else h


def key() -> bytes:
    r = subprocess.run(["secret-tool", "lookup", "application", "chrome"],
                       capture_output=True)
    if r.returncode != 0 or not r.stdout:
        sys.exit(3)
    return hashlib.pbkdf2_hmac("sha1", r.stdout, b"saltysalt", 1, 16)


def decrypt(blob: bytes) -> str:
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
    if blob[:3] not in (b"v11", b"v10"):
        return ""
    # v10 = Chrome without a keyring ("peanuts"), v11 = keyring secret
    k = key() if blob[:3] == b"v11" \
        else hashlib.pbkdf2_hmac("sha1", b"peanuts", b"saltysalt", 1, 16)
    dec = Cipher(algorithms.AES(k), modes.CBC(b" " * 16)).decryptor()
    pt = dec.update(blob[3:]) + dec.finalize()
    return pt[:-pt[-1]].decode(errors="replace")


def cmd_list() -> None:
    db = snapshot_db()
    rows = db.execute(
        "select id, origin_url, signon_realm, username_value, times_used,"
        " date_last_used from logins where blacklisted_by_user = 0"
    ).fetchall()
    # One entry per site + account (Chrome stores one per origin path)
    best: dict[tuple[str, str], tuple] = {}
    for rid, origin, realm, user, used, last in rows:
        k = (host_of(origin, realm), user)
        if k not in best or (used, last) > (best[k][3], best[k][4]):
            best[k] = (rid, k[0], user, used, last)
    out = sorted(best.values(), key=lambda e: (-e[3], -e[4], e[1], e[2]))
    json.dump([{"id": e[0], "host": e[1], "user": e[2], "used": e[3]} for e in out],
              sys.stdout)


def entry(rid: int) -> tuple[str, str]:
    row = snapshot_db().execute(
        "select username_value, password_value from logins where id = ?", (rid,)
    ).fetchone()
    if row is None:
        sys.exit("no such entry")
    return row[0], decrypt(row[1])


def clipboard(text: str) -> None:
    subprocess.run(["wl-copy", "--type", "text/plain;charset=utf-8"],
                   input=text.encode(), check=True)


def cmd_copy(rid: int) -> None:
    _, pw = entry(rid)
    # Pause the history watcher first: it would store the password at once
    subprocess.run(["systemctl", "--user", "stop", CLIPHIST_UNIT], check=False)
    clipboard(pw)
    # Detached clearer: after CLEAR_AFTER s wipe the clipboard if it still
    # holds the password (compared by hash - the secret itself is never
    # passed on the command line), then resume the history watcher.
    digest = hashlib.sha256(pw.encode()).hexdigest()
    clearer = (
        "import hashlib,subprocess,time,sys\n"
        f"time.sleep({CLEAR_AFTER})\n"
        "cur=subprocess.run(['wl-paste','--no-newline'],capture_output=True).stdout\n"
        f"if hashlib.sha256(cur).hexdigest()=='{digest}':\n"
        "    subprocess.run(['wl-copy','--clear'])\n"
        f"subprocess.run(['systemctl','--user','start','{CLIPHIST_UNIT}'])\n"
    )
    subprocess.Popen([sys.executable, "-c", clearer], start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL)
    json.dump({"ok": True, "clearAfter": CLEAR_AFTER}, sys.stdout)


def cmd_copy_user(rid: int) -> None:
    user, _ = entry(rid)
    clipboard(user)
    json.dump({"ok": True}, sys.stdout)


def cmd_show(rid: int) -> None:
    _, pw = entry(rid)
    sys.stdout.write(pw)


def main() -> None:
    args = sys.argv[1:]
    if args == ["list"]:
        cmd_list()
    elif len(args) == 2 and args[0] in ("copy", "copy-user", "show"):
        {"copy": cmd_copy, "copy-user": cmd_copy_user, "show": cmd_show}[args[0]](int(args[1]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()

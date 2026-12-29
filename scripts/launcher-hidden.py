#!/usr/bin/env python3
"""Desktop entry ids the launcher must not show on the current desktop.

Quickshell's DesktopEntries ignores OnlyShowIn/NotShowIn, so GNOME-only
apps (Settings, Extensions, ...) would show up under Hyprland where they
refuse to start. Prints one id per line, honoring XDG precedence (the
first applications dir that defines an id wins).
"""
import os

desktops = {d for d in os.environ.get("XDG_CURRENT_DESKTOP", "Hyprland").split(":") if d}
dirs = [os.path.expanduser("~/.local/share")] + [
    d for d in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":") if d]

seen = set()
for base in dirs:
    appdir = os.path.join(base, "applications")
    if not os.path.isdir(appdir):
        continue
    for name in sorted(os.listdir(appdir)):
        if not name.endswith(".desktop"):
            continue
        entry_id = name[:-8]
        if entry_id in seen:
            continue
        seen.add(entry_id)
        only, notin = None, set()
        try:
            with open(os.path.join(appdir, name), encoding="utf-8", errors="replace") as f:
                in_main = False
                for line in f:
                    line = line.strip()
                    if line.startswith("["):
                        in_main = line == "[Desktop Entry]"
                        continue
                    if not in_main or "=" not in line:
                        continue
                    k, v = line.split("=", 1)
                    if k == "OnlyShowIn":
                        only = {x for x in v.split(";") if x}
                    elif k == "NotShowIn":
                        notin = {x for x in v.split(";") if x}
        except OSError:
            continue
        if (only is not None and not (only & desktops)) or (notin & desktops):
            print(entry_id)

#!/usr/bin/env python3
"""Keyboard shortcut sheet data for the Quickshell Shortcuts overlay.

Reads the bind lines of the installed Hyprland config (the source of truth)
and prints JSON:

  [{"title": "Apps",
    "rows": [{"label": "Browser", "combos": [["SUPER", "B"], ["SUPER", "SHIFT", "↵"]]}, ...]}, ...]

The Lua file keeps its binds in a fixed shape for this:
  section("Title")                        starts a sheet section
  bind("MODS + key", "Label", ...)        one bind
  bind_run("MODS", "Label", ...)          the 1..0 number row

Usage: keybindings-list.py [hyprland.lua]   (or env HYPRLAND_LUA; default
~/.config/hypr/hyprland.lua, which is what Shortcuts.qml relies on)
"""
import json
import os
import re
import sys

CONFIG = sys.argv[1] if len(sys.argv) > 1 else os.environ.get(
    "HYPRLAND_LUA", os.path.expanduser("~/.config/hypr/hyprland.lua"))

KEYS = {
    "RETURN": "↵", "ESCAPE": "ESC", "SPACE": "SPACE", "BACKSPACE": "⌫",
    "TAB": "⇥", "DELETE": "DEL", "PRINT": "PRT SC", "COMMA": ",",
    "left": "←", "right": "→", "up": "↑", "down": "↓",
    "mouse:272": "LEFT CLICK", "mouse:273": "RIGHT CLICK",
    "mouse_down": "SCROLL ↓", "mouse_up": "SCROLL ↑",
    "XF86AudioRaiseVolume": "VOL +", "XF86AudioLowerVolume": "VOL −",
    "XF86AudioMute": "MUTE", "XF86AudioPlay": "PLAY", "XF86AudioNext": "NEXT",
    "XF86AudioPrev": "PREV",
}
# Keys bound by position carry another letter on every keyboard layout
POSITIONS = {
    "us": {"code:20": "-", "code:21": "=", "code:61": "/"},
    "de": {"code:20": "ß", "code:21": "´", "code:61": "-"},
}
MOD_ORDER = ["SUPER", "CTRL", "ALT", "SHIFT"]



def keyboard():
    try:
        with open("/etc/isola/settings.json", encoding="utf-8") as f:
            return json.load(f).get("keyboard", "")
    except (OSError, ValueError):
        return ""


KEYS |= POSITIONS.get(keyboard(), POSITIONS["us"])

SECTION = re.compile(r'^\s*section\("([^"]+)"\)')
BIND = re.compile(r'^\s*bind\("([^"]+)",\s*"([^"]+)"')
BIND_RUN = re.compile(r'^\s*bind_run\("([^"]+)",\s*"([^"]+)"')


def combo(keys, run=False):
    parts = [p.strip() for p in keys.split("+")]
    mods = [m for m in MOD_ORDER if m in parts]
    if run:
        return mods + ["1 … 0"]
    key = parts[-1]
    return mods + [KEYS.get(key, key.upper() if len(key) == 1 else key)]


def main():
    sections, order, current = {}, [], "Other"
    for line in open(CONFIG, encoding="utf-8"):
        m = SECTION.match(line)
        if m:
            current = m.group(1)
            continue
        run = False
        m = BIND.match(line)
        if not m:
            m = BIND_RUN.match(line)
            run = bool(m)
        if not m:
            continue
        keys, label = combo(m.group(1), run), m.group(2)
        if current not in sections:
            sections[current] = {}
            order.append(current)
        rows = sections[current]
        # One row per label; alternative key combos line up on the same row
        if label not in rows:
            rows[label] = {"label": label, "combos": []}
        if keys not in rows[label]["combos"]:
            rows[label]["combos"].append(keys)
    json.dump([{"title": t, "rows": list(sections[t].values())} for t in order],
              sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()

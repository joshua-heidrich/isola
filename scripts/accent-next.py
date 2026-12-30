#!/usr/bin/env python3
"""accent-next.py <wallpaper> <dark|light>: a second accent for the palette.

Red is the color of an alarm. When the accent matugen found is about as red as
that, colors.json gets an "accentNext": the strongest color of the wallpaper
that is not, run through matugen like the first one. Otherwise there is none.
"""
import colorsys
import json
import os
import re
import subprocess
import sys

ALARM, NEAR, APART = 4, 20, 38      # degrees: the red of Theme.levelStops, what counts as it, what does not


def rgb(code):
    return tuple(int(code[i:i + 2], 16) / 255 for i in (1, 3, 5))


def off(code):
    return abs((colorsys.rgb_to_hls(*rgb(code))[0] * 360 - ALARM + 180) % 360 - 180)


def main(wallpaper, mode):
    path = os.path.expanduser("~/.local/state/quickshell/colors.json")
    with open(path) as file:
        palette = json.load(file)
    palette.pop("accentNext", None)
    if off(palette["accent"]) <= NEAR and max(rgb(palette["accent"])) - min(rgb(palette["accent"])) > 0.1:
        seen = subprocess.run(["magick", wallpaper, "-resize", "100x100^", "-colors", "24", "-depth", "8", "-format", "%c", "histogram:info:-"],
                              capture_output=True, text=True).stdout
        best = (0, "")
        for count, code in re.findall(r"(\d+):.*?(#[0-9A-Fa-f]{6})", seen):
            strength = (max(rgb(code)) - min(rgb(code))) * int(count) ** 0.35
            if off(code) >= APART and max(rgb(code)) - min(rgb(code)) > 0.12:
                best = max(best, (strength, code))
        if best[1]:
            made = subprocess.run(["matugen", "color", "hex", best[1], "-m", mode, "--json", "hex", "--dry-run", "-q"], capture_output=True, text=True).stdout
            found = json.loads(made)["colors"]["primary"]
            found = found.get("default", found)
            palette["accentNext"] = found["color"] if isinstance(found, dict) else found
    with open(path + ".new", "w") as file:
        json.dump(palette, file, indent=2)
    os.replace(path + ".new", path)


if __name__ == "__main__":
    main(*sys.argv[1:3])

#!/usr/bin/env bash
# Regenerates the matugen palette from the current wallpaper and applies it.
# Honors the dark/light scheme in ~/.local/state/quickshell/color-scheme.
# Called by wallpaper-set.sh (after awww) and toggle-theme.sh (scheme flip).
set -euo pipefail

STATE_DIR="$HOME/.local/state/quickshell"
WALL=$(cat "$STATE_DIR/wallpaper" 2>/dev/null || true)
[[ -n "$WALL" && -f "$WALL" ]] || exit 0

MODE=$(cat "$STATE_DIR/color-scheme" 2>/dev/null || echo dark)
[[ "$MODE" == "light" ]] || MODE=dark

# `matugen image` needs a terminal (bug in 4.0), so the dominant color is
# extracted with ImageMagick and fed to `matugen color hex`.
HEX="$(magick "$WALL" -resize 100x100^ -colors 5 -depth 8 -format "%c" histogram:info:- 2>/dev/null \
  | awk '
      match($0, /#[0-9A-Fa-f]{6}/) {
        count = $1 + 0
        hex = substr($0, RSTART, 6 + 1)
        r = strtonum("0x" substr(hex, 2, 2))
        g = strtonum("0x" substr(hex, 4, 2))
        b = strtonum("0x" substr(hex, 6, 2))
        max = r > g ? r : g; max = max > b ? max : b
        min = r < g ? r : g; min = min < b ? min : b
        sat = max - min
        # most saturated of the top 5, ties broken by frequency
        if (sat > bestSat || (sat == bestSat && count > bestCount)) {
          bestSat = sat; bestCount = count; best = hex
        }
      }
      END { print best }
    ')"

# Black-and-white/desaturated wallpapers get a monochrome palette -
# otherwise Material You invents a colorful one from JPEG color casts.
SAT="$(magick "$WALL" -resize 3% -colorspace HSL -channel G -separate +channel \
  -format "%[fx:mean]" info: 2>/dev/null || echo 1)"
SCHEME=()
if awk -v s="$SAT" 'BEGIN { exit !(s < 0.06) }'; then
  SCHEME=(-t scheme-monochrome)
fi

if [[ -n "$HEX" ]]; then
  matugen color hex "$HEX" -m "$MODE" -q "${SCHEME[@]}" || true
fi

# In the default look red says stop. For an accent as red as that the palette
# also names the next strong color of the wallpaper (Theme.qml, ownAccent)
"$HOME/.config/isola/scripts/accent-next.py" "$WALL" "$MODE" || true

# Apply the palette to all components (Hyprland borders, hyprglass tint,
# kitty, hyprlock, btop, Discord, GTK)
"$HOME/.config/isola/scripts/theme-apply.sh" || true

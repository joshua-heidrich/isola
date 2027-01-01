#!/usr/bin/env bash
# Restores the last wallpaper at login (wallpaper-restore.service, after
# awww-daemon.service). The daemon is "started" before it listens, and its
# socket is there before it takes pictures, so try until it does. A live
# wallpaper starts by itself (live-wallpaper.service); this shows the still
# under it.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

FALLBACK="$HOME/Pictures/wallpapers/sukashi.jpg"
[ -f "$FALLBACK" ] || FALLBACK="$HOME/Pictures/wallpapers/isola.jpg"

WALL="$FALLBACK"
if [[ -f "$(state_get wallpaper)" ]]; then
  WALL="$(state_get wallpaper)"
fi

shown=""
for _ in $(seq 1 50); do
  if awww img "$WALL" --transition-type fade --transition-duration 1.2 2>/dev/null; then
    shown=1
    break
  fi
  sleep 0.1
done

# Re-apply the color scheme of the last run (borders, color files); the very
# first login has none yet and derives it from the wallpaper
if [ -f "$HOME/.local/state/quickshell/colors.json" ]; then
  "$HOME/.config/isola/scripts/theme-apply.sh" || true
else
  "$HOME/.config/isola/scripts/theme-gen.sh" || true
fi

# The colors do not depend on the picture being up, but its absence is a failure
if [ -z "$shown" ]; then
  echo "awww does not show $WALL" >&2
  exit 1
fi

#!/usr/bin/env bash
# wallpaper-set.sh <picture|video> [still|live]
# Sets the wallpaper (awww) and derives the shell colors from it (matugen).
# Remembers the wallpaper for the next login (wallpaper-restore.sh).
# A video is a live wallpaper: its still version is the wallpaper for
# everything (state file wallpaper), and live-wallpaper.service plays the
# video above it (wallpaper-live). The still version is the picture of the
# same name, else the first frame. Which of the two is meant follows from the
# file, unless the second argument says it.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

WALL="$(realpath -s "${1:?usage: wallpaper-set.sh /path/to/image-or-video [still|live]}")"
STILLS="$QS_STATE/stills"
LIVE=""
if is_video "$WALL"; then
  VERSION="${2:-live}" LIVE="$WALL"
  WALL="$(other_version "$LIVE" || true)"
else
  VERSION="${2:-still}" LIVE="$(other_version "$WALL" || true)"
fi
if [[ -z "$WALL" ]]; then
  mkdir -p "$STILLS"
  WALL="$STILLS/$(basename "$LIVE").png"
  if [[ ! -f "$WALL" || "$LIVE" -nt "$WALL" ]]; then
    video_still "$LIVE" "$STILLS/new.png"
    mv "$STILLS/new.png" "$WALL"
  fi
fi
[[ "$VERSION" == live ]] || LIVE=""

# The player fades out on an empty state file, back to the still underneath
state_set wallpaper-live ""
# The last call wins: an earlier one that still waits sees that by this mark
state_set wallpaper-turn "$$"

# Between the versions of one wallpaper nothing but the motion changes
DURATION=3 TRANSITION=random
[[ "$(state_get wallpaper)" != "$WALL" ]] || DURATION=1 TRANSITION=fade
awww img "$WALL" \
  --transition-type "$TRANSITION" \
  --transition-duration "$DURATION" \
  --transition-fps 144

state_set wallpaper "$WALL"

# hyprglass 0.8 re-blurs the bar and island glass live (layers:live_resample),
# so the transition shows through on its own; one refresh after it settled
# covers the last frame. A live wallpaper starts to move then, unless another
# one was chosen in the meantime.
(
  sleep "$DURATION"
  if [[ -n "$LIVE" && "$(state_get wallpaper-turn)" == "$$" ]]; then
    state_set wallpaper-live "$LIVE"
    systemctl --user restart live-wallpaper.service
  fi
  sleep 0.3
  glass_refresh
) &

# Palette generation + application (honors the dark/light scheme state)
"$HOME/.config/isola/scripts/theme-gen.sh"

# Stills of earlier live wallpapers
for f in "$STILLS"/*.png; do
  [[ "$f" == "$WALL" || ! -f "$f" ]] || rm -f "$f"
done

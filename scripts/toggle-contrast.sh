#!/usr/bin/env bash
# Toggle high contrast for opaque materials (none of Sukashi's own). State lives in
# ~/.local/state/quickshell/contrast-mode and survives relogin.
#   high (default): solid backgrounds are pure black/white (terminals, pills,
#                   islands - Theme.qml watches this file too)
#   normal:         solid backgrounds use the wallpaper theme color
# Irrelevant under glass/blur (the glass tint always follows the theme).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

mode=$(state_get contrast-mode high)
if [ "${1:-toggle}" = "apply" ]; then
  : # keep current mode, just re-apply
elif [ "$mode" = "high" ]; then
  mode=normal
else
  mode=high
fi
state_set contrast-mode "$mode"

# Rewrites kitty-mode.conf for the current surface + reloads the terminals
"$HOME/.config/isola/scripts/surface-set.sh" apply
# Re-derive everything that depends on the contrast mode (lock screen input)
exec "$HOME/.config/isola/scripts/theme-apply.sh"

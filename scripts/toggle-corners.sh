#!/usr/bin/env bash
# Rounded screen corners (Quick Settings > DISPLAY > Corners chip):
#   toggle-corners.sh [toggle]   flip
#   toggle-corners.sh on|off     set
# State: ~/.local/state/quickshell/screen-corners. Quickshell watches it
# (Theme.screenCorners) and draws the corners itself (ScreenCorners.qml),
# so nothing needs re-applying after a Hyprland reload.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get screen-corners off)
case "${1:-toggle}" in
  on|off) state=$1 ;;
  toggle) [ "$state" = "on" ] && state=off || state=on ;;
  *) echo "usage: toggle-corners.sh [toggle|on|off]" >&2; exit 2 ;;
esac
state_set screen-corners "$state"

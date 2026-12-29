#!/usr/bin/env bash
# CRT filter over the whole screen (Quick Settings > Appearance > Filter),
# on top of whatever theme and surface are picked:
#   toggle-crt.sh [toggle]   flip
#   toggle-crt.sh on|off     set
#   toggle-crt.sh apply      re-apply the saved state
# State: ~/.local/state/quickshell/crt-filter (Theme.qml watches it). The
# shader is config/hypr/crt.frag; crt_apply() in config/hypr/surfaces.lua
# switches it and the damage tracking it needs, and runs on every Hyprland
# start, config reload and surface apply too.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get crt-filter off)
case "${1:-toggle}" in
  apply) ;;
  on|off) state=$1 ;;
  toggle) [ "$state" = "on" ] && state=off || state=on ;;
  *) echo "usage: toggle-crt.sh [toggle|on|off|apply]" >&2; exit 2 ;;
esac
state_set crt-filter "$state"

hl_eval "dofile('$HOME/.config/hypr/surfaces.lua') crt_apply()"

#!/usr/bin/env bash
# HDR output (Quick Settings > Display > HDR):
#   toggle-hdr.sh [toggle]   flip
#   toggle-hdr.sh on|off     set
#   toggle-hdr.sh apply      re-apply the saved state
# State: ~/.local/state/quickshell/hdr (the quick settings watch it). The
# monitor rule itself is built by monitor_apply in lib.sh together with the
# display scale; theme-apply.sh -> display-scale.sh apply restores both on
# login. Fullscreen HDR games/videos switch to HDR on their own anyway
# (render:cm_auto_hdr).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get hdr off)
case "${1:-toggle}" in
  apply) ;;
  on|off) state=$1 ;;
  toggle) [ "$state" = "on" ] && state=off || state=on ;;
  *) echo "usage: toggle-hdr.sh [toggle|on|off|apply]" >&2; exit 2 ;;
esac
state_set hdr "$state"
monitor_apply

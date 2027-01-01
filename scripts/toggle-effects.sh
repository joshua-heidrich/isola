#!/usr/bin/env bash
# What a look that was added acts out on the desk (Quick Settings > Appearance > Effects):
#   toggle-effects.sh [toggle]   flip
#   toggle-effects.sh on|off     set
# State: ~/.local/state/quickshell/effects. Quickshell watches it
# (Theme.effects, Stage.qml).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get effects on)
case "${1:-toggle}" in
  on|off) state=$1 ;;
  toggle) [ "$state" = "on" ] && state=off || state=on ;;
  *) echo "usage: toggle-effects.sh [toggle|on|off]" >&2; exit 2 ;;
esac
state_set effects "$state"

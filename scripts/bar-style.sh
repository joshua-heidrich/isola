#!/usr/bin/env bash
# Look of the bar (Quick Settings > Appearance > Bar):
#   bar-style.sh pills|tiles     set
#   bar-style.sh [toggle]        flip
# State: ~/.local/state/quickshell/bar-style. Quickshell watches it
# (Theme.tiles) and swaps the bar's content itself (Bar.qml).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get bar-style pills)
case "${1:-toggle}" in
  pills|tiles) state=$1 ;;
  toggle) [ "$state" = "tiles" ] && state=pills || state=tiles ;;
  *) echo "usage: bar-style.sh [toggle|pills|tiles]" >&2; exit 2 ;;
esac
state_set bar-style "$state"

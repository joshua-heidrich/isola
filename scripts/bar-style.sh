#!/usr/bin/env bash
# Look of the bar (Quick Settings > Appearance > Bar):
#   bar-style.sh pills|tiles|runes     set
#   bar-style.sh [toggle]              the next one
# State: ~/.local/state/quickshell/bar-style. Quickshell watches it
# (Theme.barStyle) and swaps the bar's content itself (Bar.qml).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

state=$(state_get bar-style pills)
case "${1:-toggle}" in
  pills|tiles|runes) state=$1 ;;
  toggle) case "$state" in pills) state=tiles ;; tiles) state=runes ;; *) state=pills ;; esac ;;
  *) echo "usage: bar-style.sh [toggle|pills|tiles|runes]" >&2; exit 2 ;;
esac
state_set bar-style "$state"

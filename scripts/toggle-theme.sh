#!/usr/bin/env bash
# Dark/light color scheme. State lives in ~/.local/state/quickshell/color-scheme
# and survives relogin (wallpaper-restore.sh -> theme-apply.sh reads it).
#   toggle-theme.sh [toggle]     flip
#   toggle-theme.sh dark|light   pick one
#   toggle-theme.sh apply        re-apply the current one
#   dark:  matugen dark palette, black shell base, hyprglass dark theme
#   light: matugen light palette, white shell base, hyprglass light theme
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

mode=$(state_get color-scheme dark)
case "${1:-toggle}" in
  apply) ;;   # keep current mode, just re-apply
  dark|light) mode=$1 ;;
  toggle) [ "$mode" = "dark" ] && mode=light || mode=dark ;;
  *) echo "usage: toggle-theme.sh [toggle|dark|light|apply]" >&2; exit 2 ;;
esac
state_set color-scheme "$mode"

exec "$HOME/.config/isola/scripts/theme-gen.sh"

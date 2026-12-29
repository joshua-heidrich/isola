#!/usr/bin/env bash
# Screen zoom (SUPER CTRL + Z in, SUPER CTRL ALT + Z reset)
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
cur=$(hyprctl getoption cursor:zoom_factor | awk '/float:/ {print $2}')
case "${1:-reset}" in
  in) new=$(awk -v c="$cur" 'BEGIN {print (c >= 8) ? 8 : c * 2}') ;;
  *)  new=1 ;;
esac
hl_eval "hl.config({ cursor = { zoom_factor = $new } })"

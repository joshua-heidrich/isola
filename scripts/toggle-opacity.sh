#!/usr/bin/env bash
# Window transparency on/off (SUPER + BACKSPACE)
# Default must match hyprland.lua: inactive_opacity = 0.9
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
cur=$(hyprctl getoption decoration:inactive_opacity | awk '/float:/ {print $2}')
if [ "$cur" = "1.000000" ]; then
  hl_eval 'hl.config({ decoration = { inactive_opacity = 0.9 } })'
else
  hl_eval 'hl.config({ decoration = { inactive_opacity = 1.0 } })'
fi

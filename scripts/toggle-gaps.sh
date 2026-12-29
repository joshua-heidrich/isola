#!/usr/bin/env bash
# Gaps on/off (SUPER SHIFT + BACKSPACE)
# Defaults must match hyprland.lua: gaps_in = 8, gaps_out = 0/16/16/16
# (top stays 0 because of the bar zone)
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
# "css gap data: <top> <right> <bottom> <left>" - right is the tell (top stays 0)
cur=$(hyprctl getoption general:gaps_out | awk '/css gap data:/ {print $5}')
if [ "$cur" = "0" ]; then
  hl_eval 'hl.config({ general = { gaps_in = 8, gaps_out = { top = 0, right = 16, bottom = 16, left = 16 } } })'
else
  hl_eval 'hl.config({ general = { gaps_in = 0, gaps_out = 0 } })'
fi

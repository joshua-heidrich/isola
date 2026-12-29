#!/usr/bin/env bash
# Look of the shell (Quick Settings > Appearance > Design):
#   bar-style.sh <name>    pills, scenes, tiles, glyphs, village, galaxy, circus,
#                          or the name of a look of your own: a folder in ~/.config/isola/looks
#   bar-style.sh [toggle]  the next one
# State: ~/.local/state/quickshell/bar-style. Quickshell watches it
# (Theme.barStyle) and swaps bar, islands and sheets itself (Looks.qml).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

looks=(pills scenes tiles glyphs village galaxy circus)
for f in "$HOME"/.config/isola/looks/*/Look.qml; do
  [ -e "$f" ] && looks+=("$(basename "$(dirname "$f")")")
done
state=$(state_get bar-style pills)
want=${1:-toggle}
if [ "$want" = toggle ]; then
  want=pills
  for i in "${!looks[@]}"; do
    [ "${looks[$i]}" = "$state" ] && want=${looks[$(((i + 1) % ${#looks[@]}))]}
  done
elif [[ " ${looks[*]} " != *" $want "* ]]; then
  echo "usage: bar-style.sh [toggle|$(IFS='|'; echo "${looks[*]}")]" >&2; exit 2
fi
state_set bar-style "$want"
# In glass the pills are milk, scenes are cut from it letter by letter, the designs keep panes:
# the optics follow (surfaces.lua)
if [ "$(state_get surface-mode blur)" = glass ]; then
  hl_eval "dofile('$HOME/.config/hypr/surfaces.lua') surface_apply('glass')"
fi

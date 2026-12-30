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

# What the look can be made of (Looks.qml, materials()): all four, or what its Look.qml says in
#   readonly property var materials: ["glass"]
# One that cannot have the present surface takes its first one, and the next that can have the old
# one gets it back (surface-before; choosing a surface by hand forgets it)
materials_of() {
  [ "$1" = scenes ] && { echo glass; return; }
  local f said=""
  for f in "$HOME/.config/isola/looks/$1/Look.qml"; do
    [ -e "$f" ] && said=$(sed -n 's/.*property var materials: *\[\(.*\)\].*/\1/p' "$f" | tr -d '",' | head -1)
  done
  echo "${said:-glass blur solid flat}"
}
can=" $(materials_of "$want") "
have=$(state_get surface-mode blur)
before=$(state_get surface-before)
mode=$have
if [ -n "$before" ] && [[ "$can" == *" $before "* ]]; then
  mode=$before; state_set surface-before ""
elif [[ "$can" != *" $have "* ]]; then
  read -r mode _ <<< "$can"; state_set surface-before "$have"
fi
state_set bar-style "$want"
if [ "$mode" != "$have" ]; then
  SURFACE_FOLLOWS=1 exec "$HOME/.config/isola/scripts/surface-set.sh" "$mode"
fi
# In glass the pills are milk, scenes are cut from it letter by letter, the designs keep panes:
# the optics follow (surfaces.lua), and with them the terminal
if [ "$(state_get surface-mode blur)" = glass ]; then
  exec "$HOME/.config/isola/scripts/surface-set.sh" apply
fi

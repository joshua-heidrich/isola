#!/usr/bin/env bash
# Look of the shell. Sukashi has one, `pills`; others can be added, as folders in
# ~/.config/isola/looks (docs/desktop.md, "Looks"). Quick Settings > Appearance offers them then.
#   bar-style.sh <name>    pills, or the name of such a folder
#   bar-style.sh [toggle]  the next one
# State: ~/.local/state/quickshell/bar-style. Quickshell watches it
# (Theme.barStyle) and swaps bar, islands and sheets itself (Looks.qml).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

looks=(pills)
for f in "$LOOKS"/*/Look.qml; do
  [ -e "$f" ] && looks+=("$(basename "$(dirname "$f")")")
done
state=$(look_now)
want=${1:-toggle}
if [ "$want" = toggle ]; then
  want=pills
  for i in "${!looks[@]}"; do
    [ "${looks[$i]}" = "$state" ] && want=${looks[$(((i + 1) % ${#looks[@]}))]}
  done
elif [[ " ${looks[*]} " != *" $want "* ]]; then
  echo "usage: bar-style.sh [toggle|$(IFS='|'; echo "${looks[*]}")]" >&2; exit 2
fi

# What the look can be made of (Looks.qml, materials()): all there are, or what its Look.qml says in
#   readonly property var materials: ["glass"]
# One that cannot have the present surface takes its first one, and the next that can have the old
# one gets it back (surface-before; choosing a surface by hand forgets it)
can=" $(look_materials "$want") "
have=$(surface_now)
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
# In glass Sukashi is milk and a look keeps panes of its own, or has none: the optics
# follow (surfaces.lua), and with them the terminal
if [ "$mode" = glass ]; then
  exec "$HOME/.config/isola/scripts/surface-set.sh" apply
fi

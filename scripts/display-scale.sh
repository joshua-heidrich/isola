#!/usr/bin/env bash
# GNOME-style whole-desktop scaling via the Hyprland monitor scale.
# State lives in ~/.local/state/quickshell/display-scale and survives
# relogin (theme-apply.sh calls "apply" on login).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
STATE="$HOME/.local/state/quickshell/display-scale"
mkdir -p "$(dirname "$STATE")"

case "${1:-}" in
  set)
    echo "${2:?usage: display-scale.sh set <scale>}" > "$STATE"
    monitor_apply   # lib.sh: scale + HDR in one monitor rule
    ;;
  apply)
    monitor_apply
    ;;
  *)
    echo "usage: display-scale.sh set <scale> | apply" >&2
    exit 2
    ;;
esac

#!/usr/bin/env bash
# Close all windows (CTRL ALT + DELETE)
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
hyprctl clients -j | python3 -c 'import json, sys; print("\n".join(c["address"] for c in json.load(sys.stdin)))' \
  | while read -r addr; do
      [ -n "$addr" ] && hl_dispatch "hl.dsp.window.close({ window = \"address:$addr\" })"
    done

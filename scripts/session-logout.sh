#!/usr/bin/env bash
# Log out of the graphical session. Under uwsm the compositor is a systemd
# unit and `uwsm stop` brings the whole session down in order; in a plain
# (non-uwsm) Hyprland session that command is a no-op, so fall back to the
# compositor's own exit.
set -euo pipefail
if uwsm check is-active >/dev/null 2>&1; then
  exec uwsm stop
fi
exec hyprctl dispatch 'hl.dsp.exit()'

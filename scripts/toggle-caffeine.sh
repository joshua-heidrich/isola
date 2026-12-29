#!/usr/bin/env bash
# Caffeine: idle lock (hypridle) on/off (SUPER CTRL + I).
# hypridle runs as a systemd user unit in the uwsm session - stop/start
# the unit instead of killing the process (systemd would restart it).
# Silent on purpose: the bar and quick settings already show the state.
set -euo pipefail
if systemctl --user is-active --quiet hypridle.service; then
  systemctl --user stop hypridle.service
else
  systemctl --user start hypridle.service
fi

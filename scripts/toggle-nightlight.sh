#!/usr/bin/env bash
# Night light via hyprsunset on/off (SUPER CTRL + N). hyprsunset
# runs as the hyprsunset.service user unit (modules/home.nix); start/stop it
# instead of spawning and killing the process.
set -euo pipefail
if systemctl --user is-active --quiet hyprsunset.service; then
  systemctl --user stop hyprsunset.service
  notify-send -t 2000 "Night light" "off"
else
  systemctl --user start hyprsunset.service \
    || { notify-send "Night light" "hyprsunset.service missing (nixos-rebuild required)"; exit 1; }
  notify-send -t 2000 "Night light" "on (4000K)"
fi

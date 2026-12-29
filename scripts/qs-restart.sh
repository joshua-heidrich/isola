#!/usr/bin/env bash
# Restart quickshell cleanly. It runs as the quickshell.service user unit
# (modules/home.nix): a second bare "qs" would fail to claim the notification
# D-Bus name (org.freedesktop.Notifications) and leave duplicates behind,
# so let systemd do it. KillMode=process keeps what the shell launched
# (AI panel terminals, scripts) alive across the restart.
set -euo pipefail
systemctl --user restart quickshell.service

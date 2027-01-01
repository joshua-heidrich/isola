#!/usr/bin/env bash
# Toggle an app's own workspace: jump there and start the app if it has no
# window yet; if that workspace is already focused, jump back to the previous
# one. The apps are the sukashi.apps option (/etc/isola/settings.json).
# Usage: app-workspace.sh <key>
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

{ read -r ws; read -r class; read -r cmd; } < <(python3 - "${1:?usage: app-workspace.sh <key>}" <<'PY'
import json, sys
apps = json.load(open("/etc/isola/settings.json"))["apps"]
app = next((a for a in apps if a["key"] == sys.argv[1]), None)
if app is None:
    sys.exit(f"app-workspace.sh: no sukashi.apps.{sys.argv[1]}")
print(app["workspace"], app["class"], app["command"], sep="\n")
PY
)
[ -n "${cmd:-}" ] || exit 2

if [ "$(active_ws)" = "$ws" ]; then
  focus_ws previous
  exit 0
fi

focus_ws "$ws"

if ! has_client "$class"; then
  # Start through Hyprland's exec, AFTER the workspace switch: Hyprland
  # remembers the workspace that was active when it spawned a process and
  # puts the process's first window there (misc:initial_workspace_tracking).
  # Launched from this script directly, that would be the workspace the
  # bind was pressed on - the app would open there and pull the focus back.
  cmd=${cmd//\\/\\\\}; cmd=${cmd//\"/\\\"}
  hl_dispatch "hl.dsp.exec_cmd(\"uwsm app -- $cmd\")"
fi

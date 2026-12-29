#!/usr/bin/env bash
# Hyprland event watcher (panel-watch.service), fed by socket2 via socat.
#   - Tray/daemon apps quit with their last window: Nautilus
#     keep a windowless process alive (GTK only reads gtk.css at start, so
#     the next window would keep the old theme colors), Steam and Discord
#     would linger in the tray.
# ESC is never bound here: no key may switch workspaces behind the user's
# back, and the AI TUIs need ESC themselves (interrupt, close a dialog).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

sock="${XDG_RUNTIME_DIR:-}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"

# Runs as panel-watch.service: fail loudly (systemd restarts on-failure)
# instead of exiting 0 with nothing listening
command -v socat >/dev/null || { echo "socat not installed" >&2; exit 1; }
for _ in $(seq 1 100); do
  [ -S "$sock" ] && break
  sleep 0.1
done
[ -S "$sock" ] || { echo "no Hyprland event socket at $sock" >&2; exit 1; }

socat -U - "UNIX-CONNECT:$sock" | while IFS= read -r line; do
  case "$line" in
    "closewindow>>"*)
      sleep 0.3  # the client list can lag behind the event briefly
      # Nautilus keeps an invisible daemon alive that survives its windows
      if ! has_client 'org\.gnome\.Nautilus'; then
        pkill -TERM -x ".nautilus-wrapp" 2>/dev/null || true
      fi
      # Steam and Discord really quit with their last window instead of
      # living on in the tray
      if ! has_client 'steam'; then
        # Exception: keep Steam while a game is running (games start via
        # "reaper SteamLaunch AppId=...")
        if ! pgrep -f "SteamLaunch AppId" >/dev/null 2>&1; then
          pgrep -x steam >/dev/null 2>&1 && steam -shutdown >/dev/null 2>&1 || true
        fi
      fi
      if ! has_client 'discord'; then
        pkill -TERM -x ".Discord-wrappe" 2>/dev/null || true
      fi
      ;;
  esac
done
# socat ended (compositor gone or connection lost): report it
exit 1

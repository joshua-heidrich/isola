#!/usr/bin/env bash
# Locks the session with the Quickshell lock screen (shell/
# lock.qml, its own instance) - for the idle timer and sleep (hypridle's
# lock_cmd), the keybinds and the power menu.
#
# hyprlock stays as the fallback, so the session is never left unlocked or
# on a dead lock:
#   - the lock screen does not hold the lock within 4 s (a QML error,
#     Quickshell missing): hyprlock locks instead
#   - it ends without having unlocked (crash, killed): hyprlock takes over
#     the dead lock (Hyprland misc.allow_session_lock_restore)
# Handshake: lock.qml writes "locked" / "unlocked" to
# $XDG_RUNTIME_DIR/qs-lock.state.
set -uo pipefail

run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
state="$run/qs-lock.state"
read_state() { cat "$state" 2>/dev/null; }

# One lock at a time: the idle timer, sleep and the keybinds can race. The
# lock file stays held while either lock screen runs (inherited by both)
exec 9>"$run/qs-lock.flock"
flock -n 9 || exit 0
pidof hyprlock >/dev/null && exit 0

fallback() {
  echo "lock-screen: $1 - handing over to hyprlock" >&2
  rm -f "$state"
  exec hyprlock
}

rm -f "$state"
qs -p "$HOME/.config/quickshell/lock.qml" &
pid=$!

for _ in $(seq 40); do
  [ "$(read_state)" = "locked" ] && break
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.1
done
if [ "$(read_state)" != "locked" ]; then
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  fallback "the Quickshell lock did not lock within 4 s"
fi

wait "$pid"
[ "$(read_state)" = "unlocked" ] || fallback "the Quickshell lock ended without unlocking"
rm -f "$state"

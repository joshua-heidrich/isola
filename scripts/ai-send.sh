#!/usr/bin/env bash
# Types a prompt into a running AI panel terminal (kitty remote control;
# the socket is created by ai-panel.sh's spawn_window).
# Usage: ai-send.sh <kitty-pid> <text>
set -euo pipefail
pid="${1:?usage: ai-send.sh <kitty-pid> <text>}"
shift
text="$*"
[ -n "$text" ] || exit 0

# Enter comes on its own, a moment later: Codex takes text that arrives in
# one go for a paste, and an Enter within it for a new line
send() {
  printf '%s' "$text" | kitty @ --to "$1" send-text --match all --stdin 2>/dev/null || return
  sleep 0.3
  printf '\r' | kitty @ --to "$1" send-text --match all --stdin 2>/dev/null
}

# Panels listen on @ai-panel-<pid>; every other kitty (ordinary terminals
# running claude) on the global @kitty-<pid> socket from kitty.conf.
if ! send "unix:@ai-panel-$pid" && ! send "unix:@kitty-$pid"; then
  notify-send "AI chat" "This chat window has no remote socket - start a new chat to use inline prompts."
  exit 1
fi

#!/usr/bin/env bash
# Dedicated AI workspace (11, "behind the 0"), provider-agnostic.
# SUPER+A (--new): jump there and start a fresh session in a new window.
# SUPER+SHIFT+A (--pick): the same, starting in the list of past sessions.
# Without arguments (AI pill in the bar): jump there, start the active
# provider's TUI if it is empty; if already there, jump back.
# Optional argument: initial prompt (fresh session, e.g. from the launcher).
#
# The active provider comes from ai-provider.sh (claude | chatgpt |
# openrouter); it decides which TUI a fresh window runs. Existing chats
# are never touched by the toggle.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

PROVIDER=$("$HOME/.config/isola/scripts/ai-provider.sh" get)

# Claude's "do you trust this folder?" dialog would reappear on every fresh
# panel in $HOME - pre-accept it for the home directory.
if [ "$PROVIDER" = "claude" ] && [ -f "$HOME/.claude.json" ]; then
  python3 - <<'PY' 2>/dev/null || true
import json, os
p = os.path.expanduser('~/.claude.json')
d = json.load(open(p))
home = os.path.expanduser('~')
proj = d.setdefault('projects', {}).setdefault(home, {})
if not proj.get('hasTrustDialogAccepted'):
    proj['hasTrustDialogAccepted'] = True
    json.dump(d, open(p, 'w'), indent=2)
PY
fi

MAPDIR="$QS_STATE/ai-panel-sessions"
mkdir -p "$MAPDIR"

spawn_window() {
  # $1: inner command for the panel terminal; $2 (optional): session id the
  # command runs, remembered per kitty pid so the island can render the chat.
  # The remote-control socket (@ai-panel-<pid>) lets the AI island type
  # prompts into the running TUI (ai-send.sh).
  # Scrub inherited Claude-session markers (e.g. when quickshell was
  # restarted from inside a Claude session) - they would disable
  # transcript saving in the new panel session.
  # Forget mappings of panels that are gone
  for f in "$MAPDIR"/*; do
    [ -e "$f" ] || continue
    kill -0 "${f##*/}" 2>/dev/null || rm -f "$f"
  done
  # uwsm app execs in place, so $! below is still the kitty pid
  uwsm app -- kitty --class=org.ai.panel --directory="$HOME" \
    --listen-on "unix:@ai-panel-{kitty_pid}" -o allow_remote_control=socket-only \
    -e env -u CLAUDE_CODE_CHILD_SESSION -u CLAUDECODE -u CLAUDE_CODE_ENTRYPOINT \
    CLAUDE_CODE_FORCE_SESSION_PERSISTENCE=1 \
    bash -c "source ~/.config/ai/env 2>/dev/null; $1" >/dev/null 2>&1 &
  [ -n "${2:-}" ] && echo "$2" > "$MAPDIR/$!"
  spawned_pid=$!
  disown
}

# Make sure a panel the user navigated to actually holds the focus: wait for
# its window to map, focus it, and re-focus once more shortly after in case
# something (workspace switch, a late activation) took it away meanwhile.
focus_when_mapped() {
  local pid=$1 addr=""
  for _ in $(seq 1 50); do
    addr=$(hyprctl clients -j 2>/dev/null | python3 -c "
import json, sys
pid = int(sys.argv[1])
for c in json.load(sys.stdin):
    if c.get('pid') == pid:
        print(c['address']); break
" "$pid" 2>/dev/null)
    [ -n "$addr" ] && break
    sleep 0.1
  done
  [ -n "$addr" ] || return 0
  focus_window "$addr"
  sleep 0.7
  active=$(hyprctl activewindow -j 2>/dev/null \
    | python3 -c 'import json, sys; print(json.load(sys.stdin).get("address", ""))' 2>/dev/null || true)
  if [ "$active" != "$addr" ]; then
    focus_window "$addr"
  fi
}

# --new / --pick: always a new window on the AI workspace, with a fresh
# session or with the provider's list of sessions to resume
if [ "${1:-}" = "--new" ] || [ "${1:-}" = "--pick" ]; then
  case "$PROVIDER" in
    chatgpt)    bin=codex ;;
    openrouter) bin=opencode ;;
    *)          bin=claude ;;
  esac
  command -v "$bin" >/dev/null 2>&1 \
    || { notify-send "AI panel" "$bin is not installed (nixos-rebuild needed)"; exit 1; }
  [ "$1" = "--new" ] && mode=tui-fresh || mode=tui-pick
  focus_ws "$AI_WS"
  spawn_window "$("$HOME/.config/isola/scripts/ai-provider.sh" "$mode")"
  focus_when_mapped "$spawned_pid" &
  disown
  exit 0
fi

# --resume <session-id> [prompt]: reopen an old chat in a new window.
# Claude resumes natively; other providers receive the stored transcript
# as a handoff prompt, so contexts work across AIs.
if [ "${1:-}" = "--resume" ]; then
  sid="${2:?usage: ai-panel.sh --resume <session-id> [prompt]}"
  prompt="${3:-}"
  # Only navigate when the user wants to read/type there; a prompt send
  # stays in the background (pill shows the progress)
  [ -z "$prompt" ] && focus_ws "$AI_WS"
  if [ "$PROVIDER" = "claude" ]; then
    inner="claude --resume $(printf '%q' "$sid")"
    [ -n "$prompt" ] && inner="$inner $(printf '%q' "$prompt")"
  else
    ctx=$("$HOME/.config/isola/scripts/ai-transcript.sh" --handoff "$sid")
    handoff="You are taking over a conversation that was held with another AI assistant. Read the transcript and continue seamlessly as the assistant.

<transcript>
$ctx
</transcript>"
    if [ -n "$prompt" ]; then
      handoff="$handoff

The user's next message: $prompt"
    else
      handoff="$handoff

Briefly summarize where the conversation stands, then continue."
    fi
    case "$PROVIDER" in
      chatgpt)    inner="codex $(printf '%q' "$handoff")" ;;
      openrouter) inner="opencode --prompt $(printf '%q' "$handoff")" ;;
    esac
  fi
  spawn_window "$inner"
  if [ -z "$prompt" ]; then
    focus_when_mapped "$spawned_pid" &
    disown
  fi
  exit 0
fi

# With a prompt (e.g. from the launcher): open a NEW window on the AI
# workspace WITHOUT switching to it - the bar pill shows the progress.
if [ -n "${1:-}" ]; then
  sid=""
  case "$PROVIDER" in
    chatgpt)    bin=codex;    inner="codex $(printf '%q' "$1")" ;;
    openrouter) bin=opencode; inner="opencode --prompt $(printf '%q' "$1")" ;;
    *)          bin=claude
                sid=$(uuidgen)
                inner="claude --session-id $sid $(printf '%q' "$1")" ;;
  esac
  command -v "$bin" >/dev/null 2>&1 \
    || { notify-send "AI panel" "$bin is not installed (nixos-rebuild needed)"; exit 1; }
  spawn_window "$inner" "$sid"
  exit 0
fi

if [ "$(active_ws)" = "$AI_WS" ]; then
  focus_ws previous
  exit 0
fi

focus_ws "$AI_WS"

# Spawn a TUI only when the AI workspace is actually empty - existing chats
# (any provider, any window class) are simply revisited, never replaced.
occupied=$(hyprctl clients -j 2>/dev/null | python3 -c "
import json, sys
ws = int(sys.argv[1])
print(sum(1 for c in json.load(sys.stdin) if c.get('workspace', {}).get('id') == ws))
" "$AI_WS" 2>/dev/null || echo 0)

if [ "${occupied:-0}" = "0" ]; then
  case "$PROVIDER" in
    chatgpt)    bin=codex ;;
    openrouter) bin=opencode ;;
    *)          bin=claude ;;
  esac
  command -v "$bin" >/dev/null 2>&1 \
    || { notify-send "AI panel" "$bin is not installed (nixos-rebuild needed)"; exit 1; }
  spawn_window "$("$HOME/.config/isola/scripts/ai-provider.sh" tui)"
  focus_when_mapped "$spawned_pid" &
  disown
fi

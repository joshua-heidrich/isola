#!/usr/bin/env bash
# Single source of truth for the active AI provider (claude | chatgpt |
# openrouter). The AI workspace panel and the launcher read it, so switching
# in one place switches everywhere.
#
# Usage: ai-provider.sh get | set <provider> | tui | tui-fresh | tui-pick
#   tui       - interactive TUI command, resuming the last session if possible
#   tui-fresh - interactive TUI command, fresh session
#   tui-pick  - interactive TUI command, starting in its session list
#               (opencode has none on the command line: the last session)
#
# API keys live in ~/.config/ai/env (not tracked; the AI scripts source it):
#   OPENAI_API_KEY / OPENROUTER_API_KEY - codex also works via `codex login`.
set -euo pipefail
STATE="$HOME/.local/state/quickshell/ai-provider"

get() { cat "$STATE" 2>/dev/null || echo claude; }

case "${1:-get}" in
  get) get ;;
  set)
    mkdir -p "$(dirname "$STATE")"
    echo "${2:?usage: ai-provider.sh set <provider>}" > "$STATE"
    ;;
  tui)
    case "$(get)" in
      chatgpt)    echo 'codex resume --last 2>/dev/null || codex' ;;
      openrouter) echo 'opencode --continue 2>/dev/null || opencode' ;;
      *)          echo 'claude --resume' ;;
    esac
    ;;
  tui-pick)
    case "$(get)" in
      chatgpt)    echo 'codex resume' ;;
      openrouter) echo 'opencode --continue' ;;
      *)          echo 'claude --resume' ;;
    esac
    ;;
  tui-fresh)
    case "$(get)" in
      chatgpt)    echo 'codex' ;;
      openrouter) echo 'opencode' ;;
      *)          echo 'claude' ;;
    esac
    ;;
esac

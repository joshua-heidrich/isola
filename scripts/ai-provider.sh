#!/usr/bin/env bash
# The AI providers and how each one's command line tool is called. The AI
# workspace panel, the launcher and the System sheet all go through here.
#
#   claude      Claude Code       Anthropic
#   chatgpt     Codex             OpenAI
#   google      Antigravity CLI   Google (successor of the Gemini CLI)
#   openrouter  OpenCode          any model, through OpenRouter and others
#
# Usage: ai-provider.sh get | set <provider> | bin | tui | tui-fresh |
#                       tui-pick | ask <prompt>
#   get, set  - the active provider
#   bin       - the program behind it
# and the command for a terminal, as text for a shell:
#   tui       - the last session if there is one
#   tui-fresh - a new session
#   tui-pick  - the list of sessions to resume (opencode has none on the
#               command line: the last session)
#   ask       - a new session that starts with this prompt
#
# What is connected and which model answers: ai-status.py.
#
# API keys live in ~/.config/ai/env (not tracked; the AI scripts source it):
#   OPENROUTER_API_KEY for opencode. The other tools sign in with an account.
set -euo pipefail
STATE="$HOME/.local/state/quickshell/ai-provider"

get() { cat "$STATE" 2>/dev/null || echo claude; }

case "${1:-get}" in
  get) get; exit ;;
  set)
    mkdir -p "$(dirname "$STATE")"
    echo "${2:?usage: ai-provider.sh set <provider>}" > "$STATE"
    exit
    ;;
esac

prompt=""
[ "$1" != ask ] || prompt=$(printf '%q' "${2:?usage: ai-provider.sh ask <prompt>}")

case "$(get):$1" in
  chatgpt:bin)          echo codex ;;
  chatgpt:tui)          echo 'codex resume --last 2>/dev/null || codex' ;;
  chatgpt:tui-fresh)    echo codex ;;
  chatgpt:tui-pick)     echo 'codex resume' ;;
  chatgpt:ask)          echo "codex $prompt" ;;

  google:bin)           echo agy ;;
  google:tui)           echo 'agy --continue' ;;
  google:tui-fresh)     echo agy ;;
  google:tui-pick)      echo 'agy agentview' ;;
  google:ask)           echo "agy --prompt-interactive $prompt" ;;

  openrouter:bin)       echo opencode ;;
  openrouter:tui)       echo 'opencode --continue 2>/dev/null || opencode' ;;
  openrouter:tui-fresh) echo opencode ;;
  openrouter:tui-pick)  echo 'opencode --continue' ;;
  openrouter:ask)       echo "opencode --prompt $prompt" ;;

  *:bin)                echo claude ;;
  *:tui | *:tui-pick)   echo 'claude --resume' ;;
  *:tui-fresh)          echo claude ;;
  *:ask)                echo "claude $prompt" ;;
  *) echo "usage: ai-provider.sh get | set <provider> | bin | tui | tui-fresh | tui-pick | ask <prompt>" >&2; exit 2 ;;
esac

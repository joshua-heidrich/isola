#!/usr/bin/env bash
# Prints the tail of the chat living in the given window (markdown: last
# user message + last assistant reply). The window->session mapping is
# written by ai-panel.sh for spawned panels; anything else falls back to
# the most recently modified session file (the active chat keeps writing).
# Usage: ai-transcript.sh <kitty-pid>
#      | ai-transcript.sh --session <id>       (markdown tail for the island)
#      | ai-transcript.sh --handoff <id>       (plain transcript for handing
#                                               a Claude context to another AI)
set -euo pipefail
MAPDIR="$HOME/.local/state/quickshell/ai-panel-sessions"

MODE=tail
sid=""
if [ "${1:-}" = "--session" ]; then
  sid="${2:?usage: ai-transcript.sh --session <id>}"
elif [ "${1:-}" = "--handoff" ]; then
  MODE=handoff
  sid="${2:?usage: ai-transcript.sh --handoff <id>}"
else
  pid="${1:?usage: ai-transcript.sh <kitty-pid>}"
  [ -f "$MAPDIR/$pid" ] && sid=$(cat "$MAPDIR/$pid")
fi

exec python3 - "$sid" "$MODE" <<'PY'
import glob, json, os, sys

home = os.path.expanduser("~")
proj = os.path.join(home, ".claude", "projects", home.replace("/", "-"))
sid = sys.argv[1]
mode = sys.argv[2] if len(sys.argv) > 2 else "tail"

path = os.path.join(proj, sid + ".jsonl") if sid else ""
if not path or not os.path.exists(path):
    if sid:
        sys.exit(0)  # explicit session without a file: nothing to show
    files = sorted(glob.glob(os.path.join(proj, "*.jsonl")),
                   key=os.path.getmtime, reverse=True)
    if not files:
        sys.exit(0)
    path = files[0]

def text_of(msg):
    c = msg.get("content")
    if isinstance(c, str):
        return c
    out = []
    if isinstance(c, list):
        for part in c:
            if isinstance(part, dict) and part.get("type") == "text":
                out.append(part["text"])
    return "\n".join(out)

turns = []  # [(role, text)] in order, merged per turn
last_user, last_assistant = "", ""
try:
    with open(path) as fh:
        for line in fh:
            try:
                d = json.loads(line)
            except ValueError:
                continue
            if d.get("type") == "user":
                t = text_of(d.get("message", {}))
                # Skip tool-result stubs and system reminders
                if t and not t.startswith("<"):
                    turns.append(("user", t))
                    last_user = t
                    last_assistant = ""
            elif d.get("type") == "assistant":
                t = text_of(d.get("message", {}))
                if t:
                    if turns and turns[-1][0] == "assistant":
                        turns[-1] = ("assistant", turns[-1][1] + "\n\n" + t)
                    else:
                        turns.append(("assistant", t))
                    last_assistant = (last_assistant + "\n\n" + t).strip()
except OSError:
    sys.exit(0)

def clip(t, n=2500):
    t = t.strip()
    return ("…" + t[-n:]) if len(t) > n else t

if mode == "handoff":
    # Full recent transcript, plain markers, capped overall
    out = []
    for role, t in turns:
        out.append(("User: " if role == "user" else "Assistant: ") + t.strip())
    text = "\n\n".join(out)
    if len(text) > 9000:
        text = "…" + text[-9000:]
    print(text)
    sys.exit(0)

if last_user:
    print("**You**\n\n" + clip(last_user, 500) + "\n")
if last_assistant:
    print("**AI**\n\n" + clip(last_assistant))
PY

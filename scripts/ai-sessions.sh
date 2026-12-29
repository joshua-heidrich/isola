#!/usr/bin/env bash
# Lists recent AI chat sessions for the launcher's AI view as TSV:
#   <session-id> TAB <age> TAB <title>
# Claude's session store is the context pool for EVERY provider: resuming
# with Claude is native (--resume), other providers get the transcript as
# a handoff prompt (ai-panel.sh --resume -> ai-transcript.sh --handoff).
set -euo pipefail

exec python3 - <<'PY'
import glob, json, os, time

home = os.path.expanduser("~")
proj = os.path.join(home, ".claude", "projects", home.replace("/", "-"))
files = sorted(glob.glob(os.path.join(proj, "*.jsonl")),
               key=os.path.getmtime, reverse=True)[:6]

def humanize(secs):
    if secs < 3600: return f"{max(1, int(secs // 60))}m ago"
    if secs < 86400: return f"{int(secs // 3600)}h ago"
    return f"{int(secs // 86400)}d ago"

now = time.time()
for f in files:
    sid = os.path.basename(f)[:-6]
    title = ""
    try:
        with open(f) as fh:
            for i, line in enumerate(fh):
                if i > 80: break
                try:
                    d = json.loads(line)
                except ValueError:
                    continue
                if d.get("type") == "summary" and d.get("summary"):
                    title = d["summary"]
                    break
                if not title and d.get("type") == "user":
                    c = d.get("message", {}).get("content")
                    if isinstance(c, str):
                        title = c
                    elif isinstance(c, list):
                        for part in c:
                            if isinstance(part, dict) and part.get("type") == "text":
                                title = part["text"]
                                break
    except OSError:
        continue
    title = " ".join((title or "Untitled chat").split())[:70]
    print(f"{sid}\t{humanize(now - os.path.getmtime(f))}\t{title}")
PY

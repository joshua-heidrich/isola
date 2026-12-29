#!/usr/bin/env bash
# Detects every window that hosts a running AI session (claude / codex /
# agy / opencode as a descendant process) - dedicated panels AND ordinary
# terminals. Output TSV:
#   <address> TAB <kitty-pid> TAB <busy 0|1> TAB <remote 0|1> TAB <title>
# Busy = braille spinner in the window title (Claude Code and Codex show one,
# OpenCode and Antigravity do not);
# remote = a kitty control socket exists (inline prompts possible).
set -euo pipefail
exec python3 - <<'PY'
import json, os, re, socket, subprocess

AI_COMMS = {".claude-wrapped", "claude", ".codex-wrapped", "codex",
            ".opencode-wrapp", "opencode", ".agy-wrapped", "agy"}
BROWSERS = {"google-chrome", "chromium", "chromium-browser", "firefox"}

clients = json.loads(subprocess.run(
    ["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout or "[]")
by_pid = {c["pid"]: c for c in clients if c.get("pid", 0) > 0}

def ppid_of(pid):
    try:
        with open(f"/proc/{pid}/stat") as fh:
            return int(fh.read().split(") ")[-1].split()[1])
    except OSError:
        return 0

hosts = {}
for pid in os.listdir("/proc"):
    if not pid.isdigit():
        continue
    try:
        with open(f"/proc/{pid}/comm") as fh:
            comm = fh.read().strip()
    except OSError:
        continue
    if comm not in AI_COMMS:
        continue
    # Not a chat: the "Claude in Chrome" extension runs a native-messaging
    # helper (claude --chrome-native-host) under the browser process
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as fh:
            if b"--chrome-native-host" in fh.read():
                continue
    except OSError:
        continue
    # Walk up to the first ancestor that owns a Hyprland window
    p = int(pid)
    for _ in range(12):
        p = ppid_of(p)
        if p <= 1:
            break
        if p in by_pid:
            # Browsers never host a TUI session, whatever they spawn
            if by_pid[p].get("class", "").lower() not in BROWSERS:
                hosts[p] = by_pid[p]
            break

def has_remote(pid):
    for name in (f"\0ai-panel-{pid}", f"\0kitty-{pid}"):
        sk = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sk.settimeout(0.1)
        try:
            sk.connect(name)
            sk.close()
            return 1
        except OSError:
            sk.close()
    return 0

spinner = re.compile(r"[⠀-⣿]")
for pid, c in sorted(hosts.items()):
    title = c.get("title") or "Chat"
    busy = 1 if spinner.search(title) else 0
    title = spinner.sub("", title).strip() or "Chat"
    print(f"{c['address']}\t{pid}\t{busy}\t{has_remote(pid)}\t{title}")
PY

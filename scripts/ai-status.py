#!/usr/bin/env python3
"""What AI is connected to this system, and what it was asked: JSON for the
AI tab of the System sheet.

Usage: ai-status.py

  providers  every provider of the AI workspace (ai-provider.sh): the tool and
             its version, whether it is signed in and with what kind of
             account, and the model it starts with
  scan       the AI of the security scan: ready or why not, the model, and the
             requests of the last 30 days (security-audit.py logs them)

It asks the tools themselves and reads their settings. Accounts are named by
plan, never by address.
"""
import json
import os
import re
import shutil
import subprocess
import time
import tomllib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HOME = Path.home()
STATE = HOME / ".local/state/quickshell"
LOG = STATE / "ai-requests.jsonl"
DAYS = 30


def run(command: str, timeout: int = 15):
    """In the environment the panel gives the tools, with the keys of ~/.config/ai/env"""
    try:
        r = subprocess.run(["bash", "-c", ". ~/.config/ai/env 2>/dev/null; " + command],
                           capture_output=True, text=True, timeout=timeout, cwd=HOME, stdin=subprocess.DEVNULL)
        return r.returncode, re.sub(r"\x1b\[[0-9;]*m", "", r.stdout + r.stderr)
    except (OSError, subprocess.TimeoutExpired):
        return None, ""


def read(path: Path) -> str:
    try:
        return path.read_text()
    except OSError:
        return ""


def setting(path: Path, key: str) -> str:
    """One key of a JSON settings file; opencode's may have comments"""
    text = read(path)
    try:
        value = json.loads(text).get(key)
    except (ValueError, AttributeError):
        found = re.search(rf'^\s*"{key}"\s*:\s*"([^"]+)"', text, re.M)
        value = found and found[1]
    return value if isinstance(value, str) else ""


def claude():
    code, out = run("claude auth status")
    try:
        d = json.loads(out)
    except ValueError:
        return None, "", ""
    plan = str(d.get("subscriptionType") or "")
    account = plan.capitalize() + " plan" if plan else "API key" if d.get("loggedIn") else ""
    return bool(d.get("loggedIn")), account, setting(HOME / ".claude/settings.json", "model")


def codex():
    code, out = run("codex login status")
    try:
        config = tomllib.loads(read(HOME / ".codex/config.toml"))
    except tomllib.TOMLDecodeError:
        config = {}
    account = "ChatGPT account" if "ChatGPT" in out else "API key" if code == 0 else ""
    return None if code is None else code == 0, account, str(config.get("model") or "")


def antigravity():
    code, _ = run("agy login --status")
    return None if code is None else code == 0, "Google account" if code == 0 else "", \
        setting(HOME / ".gemini/antigravity-cli/settings.json", "model")


def opencode():
    code, out = run("opencode auth list")
    names = [m[1] for line in out.splitlines() if (m := re.match(r"[^\w]*([A-Z][\w. -]*?)\s{2,}\S", line))]
    config = HOME / ".config/opencode"
    return None if code != 0 else bool(names), ", ".join(dict.fromkeys(names)), \
        setting(config / "opencode.json", "model") or setting(config / "opencode.jsonc", "model")


PROVIDERS = (
    ("claude", "Anthropic", "Claude Code", "claude", claude),
    ("chatgpt", "OpenAI", "Codex", "codex", codex),
    ("google", "Google", "Antigravity CLI", "agy", antigravity),
    ("openrouter", "OpenCode", "OpenCode", "opencode", opencode),
)


def provider(entry):
    key, vendor, tool, program, ask = entry
    d = {"key": key, "vendor": vendor, "tool": tool, "installed": shutil.which(program) is not None,
         "version": "", "signedIn": None, "account": "", "model": ""}
    if d["installed"]:
        version = re.search(r"\d+\.\d+[\w.]*", run(program + " --version")[1])
        d["version"] = version[0] if version else ""
        d["signedIn"], d["account"], d["model"] = ask()
    return d


def requests():
    """The log of the last 30 days, newest first"""
    out, since = [], time.time() - DAYS * 86400
    for line in read(LOG).splitlines():
        try:
            d = json.loads(line)
            if d["time"] >= since:
                out.append(d)
        except (ValueError, KeyError, TypeError):
            continue
    return out[::-1]


def main():
    with ThreadPoolExecutor() as pool:
        providers = list(pool.map(provider, PROVIDERS))
    log = requests()
    used = next((r["model"] for r in log if r.get("model")), "")
    print(json.dumps({
        "providers": providers,
        "scan": {"model": used, "alias": "haiku", "days": DAYS, "requests": len(log),
                 "failed": sum(1 for r in log if r.get("error")),
                 "cost": round(sum(r.get("cost", 0) for r in log), 4), "recent": log[:12]},
    }))


if __name__ == "__main__":
    main()

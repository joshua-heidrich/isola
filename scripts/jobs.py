"""Work in the background, visible in the shell. Whoever scans, searches or
builds something says so here, no matter how it was started; the health pill
and the System sheet show it (modules/Jobs.qml).

    with Job("build", "Building security fixes") as job:
        job.update("ffmpeg 9.1", 1, 4)     # what, and how far if known

All jobs share one file. Each repeats itself every few seconds, so one that
was killed drops off the list by itself.
"""
import fcntl
import json
import os
import threading
import time
from pathlib import Path

JOBS = Path.home() / ".local/state/quickshell/jobs.json"
BEAT = 10
STALE = 30      # the shell uses the same


class Job:
    def __init__(self, kind, title):
        """kind: audit | search | build"""
        self.job = {"pid": os.getpid(), "kind": kind, "title": title, "item": "", "done": 0, "total": 0,
                    "started": int(time.time())}
        self.id = f"{os.getpid()}-{kind}"
        self.over = threading.Event()

    def __enter__(self):
        self.write()
        threading.Thread(target=self.beat, daemon=True).start()
        return self

    def __exit__(self, *_):
        self.over.set()
        self.write()

    def update(self, item="", done=0, total=0):
        self.job.update(item=item, done=done, total=total)
        self.write()

    def beat(self):
        while not self.over.wait(BEAT):
            self.write()

    def write(self):
        """Never a reason for the work itself to fail"""
        try:
            JOBS.parent.mkdir(parents=True, exist_ok=True)
            with open(JOBS.with_suffix(".lock"), "w") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                try:
                    jobs = json.loads(JOBS.read_text())
                except (OSError, ValueError):
                    jobs = {}
                now = time.time()
                jobs = {k: v for k, v in jobs.items() if now - v["beat"] < STALE and k != self.id}
                if not self.over.is_set():
                    jobs[self.id] = {**self.job, "beat": int(now)}
                tmp = JOBS.with_suffix(".tmp")
                tmp.write_text(json.dumps(jobs))
                tmp.replace(JOBS)
        except (OSError, ValueError, KeyError, TypeError):
            pass

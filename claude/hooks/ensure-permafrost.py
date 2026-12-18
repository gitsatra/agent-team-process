#!/usr/bin/env python3
"""Ensure the local permafrost cache proxy is running (cross-platform, quiet).

Used as a Claude Code SessionStart hook and by scripts/optimize.py. It prints
nothing on stdout so it never adds tokens to the model context.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

HOME = Path.home()
CONFIG = HOME / ".agent-team" / "permafrost.json"
PROXY = HOME / ".agent-team" / "permafrost" / "proxy" / "permafrost_proxy.py"
LOG = HOME / ".agent-team" / "permafrost.log"


def _healthy(host: str, port: int, timeout: float = 1.0) -> bool:
    try:
        with urllib.request.urlopen(f"http://{host}:{port}/permafrost/health", timeout=timeout) as r:
            if r.status != 200:
                return False
            data = json.loads(r.read().decode("utf-8", "replace"))
            return isinstance(data, dict) and data.get("ok") is True and "upstream" in data
    except Exception:
        return False


def load_config() -> dict:
    try:
        return json.loads(CONFIG.read_text(encoding="utf-8"))
    except Exception:
        return {"host": "127.0.0.1", "port": 8787, "upstream": "https://api.deepseek.com/anthropic", "mode": "aggressive"}


def start_if_needed(verbose: bool = False) -> int:
    cfg = load_config()
    host = str(cfg.get("host", "127.0.0.1"))
    port = int(cfg.get("port", 8787))
    if _healthy(host, port):
        if verbose:
            print(f"permafrost already running at http://{host}:{port}")
        return 0
    if not PROXY.exists():
        if verbose:
            print(f"permafrost proxy missing: {PROXY}", file=sys.stderr)
        return 1
    LOG.parent.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({
        "PERMAFROST_HOST": host,
        "PERMAFROST_PORT": str(port),
        "PERMAFROST_UPSTREAM": str(cfg.get("upstream", "https://api.deepseek.com/anthropic")),
        "PERMAFROST_MODE": str(cfg.get("mode", "aggressive")),
        "PERMAFROST_FREEZE_ENV": "1",
        "PERMAFROST_COALESCE": "1",
        "PERMAFROST_KEEPALIVE_S": str(cfg.get("keepalive_s", 0) or 0),
        "PERMAFROST_KEEPALIVE_IDLE_STOP_S": str(cfg.get("idle_stop_s", 7200)),
    })
    kwargs = {}
    if os.name == "nt":
        kwargs["creationflags"] = (
            getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0)
            | getattr(subprocess, "DETACHED_PROCESS", 0)
            | getattr(subprocess, "CREATE_NO_WINDOW", 0)
        )
    else:
        kwargs["start_new_session"] = True
    with open(LOG, "ab") as log:
        subprocess.Popen(
            [sys.executable, str(PROXY)],
            env=env, stdin=subprocess.DEVNULL, stdout=log, stderr=log,
            close_fds=True, **kwargs,
        )
    for _ in range(50):
        if _healthy(host, port, timeout=0.5):
            if verbose:
                print(f"permafrost started at http://{host}:{port}")
            return 0
        time.sleep(0.1)
    if verbose:
        print(f"permafrost failed to start; see {LOG}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    try:
        sys.exit(start_if_needed(verbose="--verbose" in sys.argv))
    except Exception:
        sys.exit(0)

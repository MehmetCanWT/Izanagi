"""Persistent state file and background daemon lifecycle management."""

import json
import os
import signal
import subprocess
import sys
import time

from .palette import STATE_DIR

STATE_PATH = os.path.join(STATE_DIR, "apex9-rgb.json")
PID_PATH = os.path.join(STATE_DIR, "apex9-rgb.pid")

DEFAULT_STATE = {
    "mode": "matugen",
    "effect": "random",
    "role": "source_color",
    "color": "#ff3b30",
    "brightness": 100,
    "speed": 1.0,
    "fps": 30,
    "gamma": 1.35,
}


def load_state() -> dict:
    st = dict(DEFAULT_STATE)
    try:
        with open(STATE_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)
            if isinstance(data, dict):
                st.update(data)
    except Exception:
        pass
    if isinstance(st.get("gamma"), bool):
        st["gamma"] = 1.6 if st["gamma"] else 1.0
    return st


def save_state(st: dict) -> None:
    os.makedirs(STATE_DIR, exist_ok=True)
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(st, f, indent=2)
    os.replace(tmp, STATE_PATH)


def read_daemon_pid() -> str:
    try:
        with open(PID_PATH, "r", encoding="utf-8") as f:
            pid = int(f.read().strip())
        os.kill(pid, 0)
        return str(pid)
    except Exception:
        return "none"


def stop_daemon() -> None:
    try:
        with open(PID_PATH, "r", encoding="utf-8") as f:
            pid = int(f.read().strip())
        if pid != os.getpid():
            try:
                with open(f"/proc/{pid}/cmdline", "rb") as cf:
                    cmdline = cf.read().decode("utf-8", errors="ignore")
                if "apex9" not in cmdline:
                    pid = None
            except OSError:
                pid = None
        if pid is not None and pid != os.getpid():
            os.kill(pid, signal.SIGTERM)
            for _ in range(15):
                try:
                    os.kill(pid, 0)
                    time.sleep(0.02)
                except ProcessLookupError:
                    break
    except (OSError, ValueError):
        pass
    try:
        if os.path.exists(PID_PATH):
            with open(PID_PATH, "r", encoding="utf-8") as f:
                if f.read().strip() != str(os.getpid()):
                    os.unlink(PID_PATH)
    except OSError:
        pass


def spawn_animation(entrypoint: str, effect: str) -> None:
    stop_daemon()
    subprocess.Popen(
        [sys.executable, entrypoint, "_daemon", effect],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )

"""Per-key lighting animation effects and frame loop."""

import colorsys
import math
import os
import random
import signal
import time

from .hid import CMD_DIRECT, LAYOUT, REPORT_LEN, find_device, send_frame
from .palette import STATE_DIR, lerp_rgb, sample_palette, to_led_bytes
from .state import PID_PATH

EFFECTS = ("random", "wave", "aurora", "breathe", "rainbow", "sparkle")


def eval_effect(
    effect: str,
    palette: list[tuple[float, float, float]],
    x: float,
    y: float,
    t: float,
    phase: float,
) -> tuple[float, float, float]:
    if effect == "rainbow":
        return colorsys.hsv_to_rgb((x * 0.85 + y * 0.18 - t * 0.22) % 1.0, 1.0, 1.0)
    if effect == "breathe":
        pulse = 0.22 + 0.78 * (0.5 + 0.5 * math.sin(t * 1.4))
        base = sample_palette(palette, t * 0.08 + x * 0.12)
        return (base[0] * pulse, base[1] * pulse, base[2] * pulse)
    if effect == "aurora":
        u = (
            0.5
            + 0.28 * math.sin(x * 4.2 + t * 0.85)
            + 0.22 * math.cos(y * 3.8 - t * 0.65)
            + 0.15 * math.sin((x + y) * 3.1 + t * 0.5)
        )
        shimmer = 0.72 + 0.28 * math.sin(x * 5.0 - y * 2.5 + t * 1.4)
        base = sample_palette(palette, u)
        return (base[0] * shimmer, base[1] * shimmer, base[2] * shimmer)
    if effect == "sparkle":
        base = sample_palette(palette, x * 0.5 + t * 0.07)
        sp = math.pow(max(0.0, math.sin(t * 2.6 + phase)), 14.0)
        return lerp_rgb((base[0] * 0.52, base[1] * 0.52, base[2] * 0.52), (1.0, 0.98, 0.92), sp)
    u = x * 0.95 + y * 0.35 - t * 0.28
    sheen = 0.84 + 0.16 * math.sin((x * 2.4 + y * 0.9 - t * 1.1) * math.pi)
    base = sample_palette(palette, u)
    return (base[0] * sheen, base[1] * sheen, base[2] * sheen)


def _init_random_keys(palette: list[tuple[float, float, float]], now: float, speed: float) -> list[list]:
    rng = random.Random()
    n_pal = len(palette)
    keys = []
    for _ in LAYOUT:
        idx = rng.randrange(n_pal)
        nxt = (idx + rng.randrange(1, n_pal)) % n_pal if n_pal > 1 else 0
        dur = rng.uniform(0.60, 1.45) / max(0.25, speed)
        cur_v = rng.uniform(0.70, 1.0)
        nxt_v = rng.uniform(0.72, 1.0)
        c0 = tuple(ch * cur_v for ch in palette[idx])
        c1 = tuple(ch * nxt_v for ch in palette[nxt])
        keys.append([c0, c1, nxt, now - rng.uniform(0.0, dur), dur])
    return keys


def _step_random_key(state: list, palette: list[tuple[float, float, float]], now: float, speed: float, rng: random.Random) -> tuple[float, float, float]:
    c0, c1, last_idx, start_t, dur = state
    elapsed = now - start_t
    if elapsed >= dur:
        n_pal = len(palette)
        nxt = (last_idx + rng.randrange(1, n_pal)) % n_pal if n_pal > 1 else 0
        gain = 1.0 if rng.random() < 0.35 else rng.uniform(0.68, 0.96)
        new_target = tuple(ch * gain for ch in palette[nxt])
        new_dur = rng.uniform(0.55, 1.35) / max(0.25, speed)
        state[0] = c1
        state[1] = new_target
        state[2] = nxt
        state[3] = now
        state[4] = new_dur
        return c1
    u = max(0.0, min(1.0, elapsed / max(0.001, dur)))
    u = u * u * (3.0 - 2.0 * u)
    return lerp_rgb(c0, c1, u)


def run_animation(
    effect: str,
    palette: list[tuple[float, float, float]],
    brightness: int,
    speed: float,
    fps: int,
    gamma: float,
) -> int:
    dev = find_device()
    if not dev:
        return 1

    os.makedirs(STATE_DIR, exist_ok=True)
    with open(PID_PATH, "w", encoding="utf-8") as f:
        f.write(str(os.getpid()))

    running = True

    def _stop(_sig, _frame):
        nonlocal running
        running = False

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)

    scale = max(0, min(100, brightness)) / 100.0
    frame_dt = 1.0 / max(5, min(60, fps))
    buf = bytearray(REPORT_LEN)
    buf[0] = 0x00
    buf[1] = CMD_DIRECT
    buf[2] = len(LAYOUT)
    for i, (k, _, _) in enumerate(LAYOUT):
        buf[3 + i * 4] = k

    phases = [((k * 2654435761) & 0xFFFF) / 65535.0 * math.tau for k, _, _ in LAYOUT]
    t0 = time.monotonic()
    rng = random.Random()
    random_keys = _init_random_keys(palette, t0, speed) if effect == "random" else None

    try:
        fd = os.open(dev, os.O_RDWR)
    except OSError:
        return 1

    try:
        while running:
            frame_start = time.monotonic()
            t = (frame_start - t0) * speed

            for i, (_, x, y) in enumerate(LAYOUT):
                if random_keys is not None:
                    rgb = _step_random_key(random_keys[i], palette, frame_start, speed, rng)
                else:
                    rgb = eval_effect(effect, palette, x, y, t, phases[i])
                r, g, b = to_led_bytes(rgb, scale, gamma)
                o = 4 + i * 4
                buf[o] = r
                buf[o + 1] = g
                buf[o + 2] = b

            try:
                send_frame(fd, buf)
            except OSError:
                break

            rem = frame_dt - (time.monotonic() - frame_start)
            if rem > 0:
                time.sleep(rem)
    finally:
        os.close(fd)
        try:
            if os.path.exists(PID_PATH):
                with open(PID_PATH, "r", encoding="utf-8") as f:
                    if f.read().strip() == str(os.getpid()):
                        os.unlink(PID_PATH)
        except OSError:
            pass
    return 0

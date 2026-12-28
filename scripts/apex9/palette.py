"""Color math, wallpaper hue extraction, and Matugen vivid palette loading."""

import colorsys
import hashlib
import json
import os
import re
import subprocess

STATE_DIR = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "izanagi")
COLORS_PATH = os.path.expanduser("~/.config/quickshell/colors.json")
PALETTE_STATE_PATH = os.path.join(STATE_DIR, "palette.json")
WP_THUMBS_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "izanagi", "wp-thumbs")


def parse_hex(s: str) -> tuple[float, float, float]:
    h = s.strip().lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    if len(h) != 6:
        raise ValueError(f"Invalid hex color: {s}")
    return int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0


def fmt_hex(rgb: tuple[float, float, float]) -> str:
    return "#{:02x}{:02x}{:02x}".format(
        max(0, min(255, round(rgb[0] * 255))),
        max(0, min(255, round(rgb[1] * 255))),
        max(0, min(255, round(rgb[2] * 255))),
    )


def boost_vivid(rgb: tuple[float, float, float]) -> tuple[float, float, float]:
    """Keep the exact hue while boosting saturation and brightness for vivid LEDs."""
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    if s > 0.06:
        s = min(1.0, max(0.78, s * 1.75))
        v = min(1.0, max(0.94, v * 1.15))
    else:
        v = min(1.0, max(0.75, v))
    return colorsys.hsv_to_rgb(h, s, v)


def to_led_bytes(rgb: tuple[float, float, float], scale: float, gamma: float) -> tuple[int, int, int]:
    out = []
    for c in rgb:
        x = max(0.0, min(1.0, c))
        if gamma != 1.0:
            x = pow(x, gamma)
        out.append(max(0, min(255, round(x * scale * 255))))
    return out[0], out[1], out[2]


def lerp_rgb(a: tuple[float, float, float], b: tuple[float, float, float], t: float) -> tuple[float, float, float]:
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def sample_palette(palette: list[tuple[float, float, float]], u: float) -> tuple[float, float, float]:
    n = len(palette)
    if n == 1:
        return palette[0]
    p = (u % 1.0) * n
    i = int(p) % n
    j = (i + 1) % n
    f = p - int(p)
    f = f * f * (3.0 - 2.0 * f)
    return lerp_rgb(palette[i], palette[j], f)


def hue_shift(rgb: tuple[float, float, float], delta: float) -> tuple[float, float, float]:
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    return colorsys.hsv_to_rgb((h + delta) % 1.0, max(0.88, s), max(0.96, v))


def extract_wallpaper_palette() -> list[tuple[float, float, float]]:
    """Extract dominant vivid hues directly from the active wallpaper."""
    try:
        with open(PALETTE_STATE_PATH, "r", encoding="utf-8") as f:
            wp = json.load(f).get("wallpaper", "")
    except Exception:
        return []
    if not wp or not os.path.exists(wp):
        return []
    try:
        mtime = str(int(os.path.getmtime(wp)))
        key = hashlib.sha256(f"{wp}:{mtime}".encode()).hexdigest()
        thumb = os.path.join(WP_THUMBS_DIR, f"{key}.png")
        src = thumb if os.path.exists(thumb) else wp
        out = subprocess.check_output(
            ["magick", src, "-resize", "96x96", "+dither", "-colors", "14", "-format", "%c", "histogram:info:-"],
            text=True,
            stderr=subprocess.DEVNULL,
            timeout=3,
        )
    except Exception:
        return []

    buckets: list[tuple[int, float, tuple[float, float, float]]] = []
    for line in out.splitlines():
        m = re.search(r"^\s*(\d+):.*#([0-9A-Fa-f]{6})\b", line)
        if not m:
            continue
        cnt = int(m.group(1))
        rgb = parse_hex("#" + m.group(2))
        h, s, v = colorsys.rgb_to_hsv(*rgb)
        if s < 0.14 or v < 0.16:
            continue
        score = cnt * (0.45 + s * 1.8)
        buckets.append((int(score), h, boost_vivid(rgb)))

    buckets.sort(key=lambda x: x[0], reverse=True)
    picked: list[tuple[float, float, float]] = []
    hues: list[float] = []
    for _, h, rgb in buckets:
        if not hues or all(min(abs(h - eh), 1.0 - abs(h - eh)) > 0.042 for eh in hues):
            picked.append(rgb)
            hues.append(h)
        if len(picked) >= 5:
            break
    return picked


def load_vivid_palette(primary_role: str = "source_color") -> list[tuple[float, float, float]]:
    """Build a vivid palette matching the active wallpaper or an explicit Matugen role."""
    explicit_role = bool(primary_role and primary_role != "source_color")
    if not explicit_role:
        wp_pal = extract_wallpaper_palette()
        if wp_pal:
            if len(wp_pal) == 1:
                base = wp_pal[0]
                return [hue_shift(base, -0.04), base, hue_shift(base, 0.04)]
            return wp_pal

    try:
        with open(COLORS_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        data = {}

    picked: list[tuple[float, float, float]] = []
    hues: list[float] = []
    for role in (primary_role, "source_color", "primary", "tertiary", "secondary"):
        val = data.get(role)
        if not isinstance(val, str) or not val.startswith("#"):
            continue
        rgb = boost_vivid(parse_hex(val))
        h = colorsys.rgb_to_hsv(*rgb)[0]
        if not hues or all(min(abs(h - eh), 1.0 - abs(h - eh)) > 0.042 for eh in hues):
            picked.append(rgb)
            hues.append(h)

    if not picked:
        base = boost_vivid(parse_hex("#ff3b30"))
        return [hue_shift(base, -0.04), base, hue_shift(base, 0.04)]
    if len(picked) == 1:
        base = picked[0]
        return [hue_shift(base, -0.04), base, hue_shift(base, 0.04)]
    return picked[:5]

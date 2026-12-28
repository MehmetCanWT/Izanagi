"""CLI argument parser and command dispatcher for apex9-rgb."""

import json
import sys

from .effects import EFFECTS, run_animation
from .hid import find_device, send_clear, send_solid
from .palette import boost_vivid, fmt_hex, hue_shift, load_vivid_palette, parse_hex, to_led_bytes
from .state import load_state, read_daemon_pid, save_state, spawn_animation, stop_daemon


def usage() -> None:
    print(
        "Usage: apex9-rgb [options] <command>\n"
        "Options: --raw (gamma=1.0)  --speed <0.1-5.0>  --fps <5-60>\n"
        "Commands:\n"
        "  random | wave | aurora | breathe | rainbow | sparkle [brightness]\n"
        "                                 Run vivid animated effect\n"
        "  matugen [effect|solid] [role] [brightness]\n"
        "                                 Vivid multi-color wallpaper sync (default: random)\n"
        "  matugen --sync                 Reload only if mode is matugen\n"
        "  #RRGGBB [brightness]           Solid vivid hex color\n"
        "  <r> <g> <b> [brightness]       Solid RGB color (0-255)\n"
        "  brightness <0-100>             Adjust brightness and restart current mode\n"
        "  speed <0.1-5.0>                Adjust animation speed\n"
        "  stop                           Stop running animation\n"
        "  off                            Turn LEDs off\n"
        "  reset                          Return to keyboard onboard lighting\n"
        "  restore                        Restore saved effect/color on login\n"
        "  status                         Show device, active daemon, palette & state"
    )


def parse_flags(args: list[str]) -> tuple[list[str], bool, bool, float | None, int | None]:
    raw = False
    sync_only = False
    speed_override = None
    fps_override = None
    cleaned: list[str] = []
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--raw":
            raw = True
        elif a == "--sync":
            sync_only = True
        elif a == "--speed" and i + 1 < len(args):
            speed_override = max(0.1, min(5.0, float(args[i + 1])))
            i += 1
        elif a == "--fps" and i + 1 < len(args):
            fps_override = max(5, min(60, int(args[i + 1])))
            i += 1
        else:
            cleaned.append(a)
        i += 1
    return cleaned, raw, sync_only, speed_override, fps_override


def apply_solid_color(dev: str, st: dict, rgb: tuple[float, float, float], brightness: int, raw: bool) -> int:
    stop_daemon()
    vivid = rgb if raw else boost_vivid(rgb)
    st.update({"mode": "solid", "effect": "solid", "color": fmt_hex(rgb), "brightness": max(0, min(100, brightness))})
    led = to_led_bytes(vivid, st["brightness"] / 100.0, st["gamma"])
    send_solid(dev, led)
    save_state(st)
    print(f"{st['color']} -> vivid {fmt_hex(vivid)} @ {st['brightness']}% -> #{led[0]:02x}{led[1]:02x}{led[2]:02x}")
    return 0


def main(entrypoint: str, argv: list[str] | None = None) -> int:
    cleaned, raw, sync_only, speed_override, fps_override = parse_flags(sys.argv[1:] if argv is None else argv)
    if not cleaned or cleaned[0] in ("-h", "--help", "help"):
        usage()
        return 0 if cleaned else 1

    st = load_state()
    if raw:
        st["gamma"] = 1.0
    if speed_override is not None:
        st["speed"] = speed_override
    if fps_override is not None:
        st["fps"] = fps_override

    cmd = cleaned[0].lower()

    if cmd == "_daemon":
        effect = cleaned[1] if len(cleaned) > 1 else st.get("effect", "random")
        if st.get("mode", "matugen") == "solid":
            base = boost_vivid(parse_hex(st.get("color", "#ff3b30")))
            palette = [hue_shift(base, -0.07), base, hue_shift(base, 0.08)]
        else:
            palette = load_vivid_palette(st.get("role", "source_color"))
        return run_animation(effect, palette, int(st.get("brightness", 100)), float(st.get("speed", 1.0)), int(st.get("fps", 25)), float(st.get("gamma", 1.6)))

    if cmd == "status":
        pal = [fmt_hex(c) for c in load_vivid_palette(st.get("role", "source_color"))]
        print(f"device: {find_device() or 'not found'}")
        print(f"daemon_pid: {read_daemon_pid()}")
        print(f"vivid_palette: {pal}")
        print(json.dumps(st, indent=2))
        return 0

    if cmd == "stop":
        stop_daemon()
        print("Animation stopped.")
        return 0

    if sync_only and st.get("mode") != "matugen":
        return 0

    dev = find_device()
    if not dev:
        if sync_only:
            return 0
        print("Apex 9 Mini (1038:1620, 0xFFC0) not found.", file=sys.stderr)
        return 1

    if cmd == "reset":
        stop_daemon()
        send_clear(dev)
        st["mode"] = "onboard"
        save_state(st)
        print("Reset to onboard firmware lighting.")
        return 0

    if cmd == "off":
        stop_daemon()
        send_solid(dev, (0, 0, 0))
        st["mode"] = "off"
        save_state(st)
        print("LEDs off.")
        return 0

    if cmd in EFFECTS:
        if len(cleaned) >= 2 and cleaned[1].isdigit():
            st["brightness"] = max(0, min(100, int(cleaned[1])))
        st["mode"] = "matugen"
        st["effect"] = cmd
        save_state(st)
        pal = [fmt_hex(c) for c in load_vivid_palette(st.get("role", "source_color"))]
        spawn_animation(entrypoint, cmd)
        print(f"{cmd} @ {st['brightness']}% speed={st['speed']} palette={pal}")
        return 0

    if cmd == "speed" and len(cleaned) >= 2:
        st["speed"] = max(0.1, min(5.0, float(cleaned[1])))
        save_state(st)
        if st.get("effect") in EFFECTS and st.get("mode") in ("matugen", "solid"):
            spawn_animation(entrypoint, st["effect"])
        print(f"speed={st['speed']}")
        return 0

    if cmd == "brightness" and len(cleaned) >= 2:
        st["brightness"] = max(0, min(100, int(cleaned[1])))
        save_state(st)
        if st.get("mode") == "matugen" and st.get("effect") in EFFECTS:
            spawn_animation(entrypoint, st["effect"])
            print(f"matugen {st['effect']} @ {st['brightness']}%")
        else:
            base = boost_vivid(parse_hex(st.get("color", "#ff3b30")))
            led = to_led_bytes(base, st["brightness"] / 100.0, float(st.get("gamma", 1.6)))
            send_solid(dev, led)
            print(f"{st.get('color')} @ {st['brightness']}% -> #{led[0]:02x}{led[1]:02x}{led[2]:02x}")
        return 0

    if cmd == "restore":
        mode = st.get("mode", "matugen")
        if mode == "onboard":
            stop_daemon()
            send_clear(dev)
        elif mode == "off":
            stop_daemon()
            send_solid(dev, (0, 0, 0))
        elif mode == "matugen" and st.get("effect", "random") in EFFECTS:
            spawn_animation(entrypoint, st.get("effect", "random"))
        else:
            stop_daemon()
            base = boost_vivid(parse_hex(st.get("color", "#ff3b30")))
            led = to_led_bytes(base, int(st.get("brightness", 100)) / 100.0, float(st.get("gamma", 1.6)))
            send_solid(dev, led)
        return 0

    if cmd == "matugen":
        effect = st.get("effect", "random")
        role = st.get("role", "source_color")
        brightness = int(st.get("brightness", 100))
        for a in cleaned[1:]:
            al = a.lower()
            if al in EFFECTS or al == "solid":
                effect = al
            elif a.isdigit():
                brightness = max(0, min(100, int(a)))
            else:
                role = a
        pal = load_vivid_palette(role)
        st.update({
            "mode": "matugen",
            "effect": effect,
            "role": role,
            "color": fmt_hex(pal[0]),
            "brightness": brightness,
            "gamma": 1.0 if raw else float(st.get("gamma", 1.6)),
        })
        save_state(st)
        if effect == "solid":
            stop_daemon()
            led = to_led_bytes(pal[0], brightness / 100.0, st["gamma"])
            send_solid(dev, led)
            if not sync_only:
                print(f"matugen solid {role}: {fmt_hex(pal[0])} @ {brightness}% -> #{led[0]:02x}{led[1]:02x}{led[2]:02x}")
        else:
            spawn_animation(entrypoint, effect)
            if not sync_only:
                print(f"matugen {effect} ({role}) @ {brightness}% palette={[fmt_hex(c) for c in pal]}")
        return 0

    if cmd.startswith("#") or (len(cmd) == 6 and all(c in "0123456789abcdef" for c in cmd)):
        brightness = int(cleaned[1]) if len(cleaned) >= 2 else int(st.get("brightness", 100))
        return apply_solid_color(dev, st, parse_hex(cleaned[0]), brightness, raw)

    if len(cleaned) >= 3 and all(a.isdigit() for a in cleaned[:3]):
        rgb = tuple(max(0, min(255, int(x))) / 255.0 for x in cleaned[:3])
        brightness = int(cleaned[3]) if len(cleaned) >= 4 else int(st.get("brightness", 100))
        return apply_solid_color(dev, st, rgb, brightness, raw)

    usage()
    return 1

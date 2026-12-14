"""Detect active Linux games (CS2, Minecraft, Steam/Proton, Lutris, emulators) via /proc."""
import os
import sys
from pathlib import Path

EXACT_COMMS = {
    "cs2",
    "dota2",
    "hl2_linux",
    "tf_linux64",
    "gamescope",
    "reaper",
    "factorio",
    "terraria",
    "terraria.bin.x86_64",
    "stardewvalley",
    "valheim.x86_64",
    "osu!",
    "sober",
    "mcpelauncher-client",
    "ryujinx",
    "yuzu",
    "eden",
    "citron",
    "rpcs3",
    "pcsx2-qt",
    "dolphin-emu",
    "retroarch",
}

MINECRAFT_MARKERS = (
    "net.minecraft",
    "--gamedir",
    "--assetsdir",
    "com.mojang",
    "lwjgl",
)

WINE_GAME_PATHS = (
    "/steamapps/common/",
    "/games/",
    "/lutris/",
    "/heroic/",
)


def load_custom_comms():
    cfg = Path.home() / ".config/noctalia/auto-games.txt"
    if not cfg.is_file():
        return set()
    out = set()
    for raw in cfg.read_text(errors="ignore").splitlines():
        line = raw.strip().lower()
        if line and not line.startswith("#"):
            out.add(line)
    return out


def detect_game():
    exact = EXACT_COMMS | load_custom_comms()
    my_pid = str(os.getpid())

    for entry in os.scandir("/proc"):
        if not entry.name.isdigit() or entry.name == my_pid:
            continue
        base = entry.path
        try:
            comm = Path(base, "comm").read_text(errors="ignore").strip().lower()
        except OSError:
            continue
        if not comm:
            continue

        if comm in exact:
            return comm

        if comm == "java":
            try:
                cmd = Path(base, "cmdline").read_bytes().replace(b"\x00", b" ").decode("utf-8", "ignore").lower()
            except OSError:
                continue
            if any(m in cmd for m in MINECRAFT_MARKERS):
                return "minecraft"

        if comm in ("wine64-preloader", "wine-preloader", "wineserver") or comm.endswith(".exe"):
            try:
                cmd = Path(base, "cmdline").read_bytes().replace(b"\x00", b" ").decode("utf-8", "ignore").lower()
            except OSError:
                continue
            if any(p in cmd for p in WINE_GAME_PATHS):
                return comm

    return None


if __name__ == "__main__":
    found = detect_game()
    if found:
        print(found)
        sys.exit(0)
    sys.exit(1)

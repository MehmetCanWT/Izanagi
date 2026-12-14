# Izanagi

**Umbriel** + **[Noctalia](https://github.com/noctalia-dev/noctalia)** desktop dotfiles.

## Directory Structure

```text
Izanagi/
├── config/
│   ├── fontconfig/         # 0xProto Nerd Font defaults
│   ├── ghostty/            # Ghostty terminal (Noctalia dynamic theme)
│   ├── gtk-3.0/            # GTK 3 settings + Noctalia dynamic colors
│   ├── gtk-4.0/            # GTK 4 / libadwaita settings + Noctalia dynamic colors
│   ├── nbfc/               # nbfc-linux settings & Acer Nitro AN515-57 fan curve
│   ├── noctalia/           # Noctalia shell config & custom Izanagi palette
│   ├── noctalia-plugins/   # Local izanagi/desktop widget plugin (CPU/RAM/GPU, Sonata cover & synced lyrics)
│   ├── rustfetch/          # System fetch config & logos
│   ├── swayimg/            # Lightweight Wayland image viewer config
│   └── umbriel/            # Umbriel compositor config, theme include & fullscreen helper
├── scripts/
│   ├── game-run            # Per-process GPU/GameMode wrapper + idle inhibit
│   ├── phone-mirror        # Low-latency Android scrcpy mirror (AMOLED screen-off guard)
│   ├── phone-rotate        # Portrait/Landscape rotation toggle for mirrored scrcpy devices
│   ├── phone-second-screen # Umbriel headless display + WayVNC (phone/tablet 2nd screen)
│   └── virtual-monitor     # Compatibility wrapper forwarding to phone-second-screen
├── assets/
│   ├── fonts/              # 0xProto Nerd Font
│   └── wallpapers/         # Bundled wallpapers
└── install.sh              # Setup & symlink script
```

## Core Stack

- **Compositor & Shell:** Umbriel (`umbriel`, `xdg-desktop-portal-umbriel`), [Noctalia](https://github.com/noctalia-dev/noctalia)
- **Desktop Widgets (`izanagi/desktop`):**
  - Transparent CPU / RAM / GPU live usage graphs (`resources.luau`)
  - Sonata cover art (static + `ffmpeg` animated `pixelStream`), playback progress & controls (`sonata.luau`, `motion.py`)
  - 60 FPS word-synced karaoke lyrics overlay from Sonata's `$XDG_RUNTIME_DIR/sonata/` telemetry (`lyrics.luau`)
- **Terminal & Fetch:** [Ghostty](https://github.com/ghostty-org/ghostty), [rustfetch](https://github.com/MehmetCanWT/rustfetch)
- **Apps & Utilities:** [Luciole](https://github.com/noctalia-dev/luciole), [Helium Browser](https://github.com/imputnet/helium-linux), [swayimg](https://github.com/artemsen/swayimg), [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [0xProto](https://github.com/0xType/0xProto), [nbfc-linux](https://github.com/nbfc-linux/nbfc-linux), [scrcpy](https://github.com/Genymobile/scrcpy), [wayvnc](https://github.com/any1/wayvnc)

## Installation

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

## Games

Use `game-run` per process for `gamemoderun`, idle inhibition, and NVIDIA PRIME offloading when detected:

```bash
game-run <command> [args...]
```

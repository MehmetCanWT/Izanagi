# Izanagi

**[Hyprland](https://github.com/hyprwm/Hyprland) 0.57+ (Native Lua)** + **[Waybar](https://github.com/Alexays/Waybar)** + **[Matugen](https://github.com/InioX/matugen) (Material You 3)** dotfiles.

## Directory Structure

```text
Izanagi/
├── config/
│   ├── fontconfig/         # 0xProto Nerd Font defaults
│   ├── ghostty/            # Ghostty terminal + dynamic Matugen palette
│   ├── gtk-3.0/            # GTK 3 settings + dynamic Matugen colors (`adw-gtk3-dark`)
│   ├── gtk-4.0/            # GTK 4 / libadwaita settings + dynamic Matugen colors
│   ├── hypr/               # Modular Hyprland Lua config, hyprlock, hypridle, hyprpaper & scripts
│   ├── systemd/user/       # User services for bar, idle, wallpaper, OSD & clipboard
│   ├── matugen/            # Material You 3 templates (Waybar, Hyprland, Ghostty, GTK, Luciole)
│   ├── nbfc/               # nbfc-linux active settings & Acer Nitro AN515-57 custom fan curve
│   ├── waybar/              # Bar, workspaces, tray and system status
│   ├── rustfetch/          # System fetch config & logos
│   └── swayimg/            # Lightweight Wayland image viewer config (60% WASD)
├── scripts/
│   ├── apply-wallpaper     # Hyprpaper + vibrant Matugen theme applier
│   ├── game-run            # Per-process GPU/GameMode wrapper + idle inhibit
│   ├── phone-mirror        # Low-latency Android scrcpy mirror (AMOLED screen-off guard)
│   ├── phone-rotate        # Portrait/Landscape rotation toggle for mirrored scrcpy devices
│   └── virtual-monitor     # Hyprland headless display + WayVNC (phone/tablet 2nd screen)
├── assets/
│   ├── fonts/              # 0xProto Nerd Font
│   └── wallpapers/         # Bundled wallpapers
└── install.sh              # Setup & symlink script
```

## Core Stack & External Projects

- **Compositor & Core Daemons:** [Hyprland](https://github.com/hyprwm/Hyprland), [Waybar](https://github.com/Alexays/Waybar), [hyprpaper](https://github.com/hyprwm/hyprpaper), [hypridle](https://github.com/hyprwm/hypridle), [hyprlock](https://github.com/hyprwm/hyprlock), [mako](https://github.com/emersion/mako), [Matugen](https://github.com/InioX/matugen)
- **Terminal & Fetch:** [Ghostty](https://github.com/ghostty-org/ghostty), [rustfetch](https://github.com/MehmetCanWT/rustfetch) (auto-installed by `install.sh` + custom logo/config under `config/rustfetch/`)
- **Apps & Styling:** [Luciole](https://github.com/noctalia-dev/luciole), [Helium Browser](https://github.com/imputnet/helium-linux), [swayimg](https://github.com/artemsen/swayimg), [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [0xProto](https://github.com/0xType/0xProto) ([Nerd Fonts](https://github.com/ryanoasis/nerd-fonts))
- **Utilities & Fan Control:** [cliphist](https://github.com/sentriz/cliphist), [KDE Connect](https://kdeconnect.kde.org/), [nbfc-linux](https://github.com/nbfc-linux/nbfc-linux), [scrcpy](https://github.com/Genymobile/scrcpy), [wayvnc](https://github.com/any1/wayvnc)

## Desktop Modules

- **Bar:** Waybar workspaces, tray, clock, volume, brightness, network, Bluetooth and battery.
- **Launcher (`SUPER + Space`):** fuzzel.
- **Wallpaper (`SUPER + W`):** fuzzel + [Matugen](https://github.com/InioX/matugen) + hyprpaper.
- **Clipboard (`SUPER + V`):** fuzzel + [cliphist](https://github.com/sentriz/cliphist).
- **OSD and notifications:** wob and mako.
- **Session and switcher:** [hyprlock](https://github.com/hyprwm/hyprlock) and native Hyprland window cycling.

## Installation

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

Optional Hyprland plugins are not required for core startup. Install them explicitly:

```bash
IZANAGI_INSTALL_PLUGINS=1 ./install.sh
```

`hyprland.conf` is the stable default entry point. It loads modular `hyprland.lua`.
The monitor module uses preferred modes by default. Set `IZANAGI_PRIMARY_OUTPUT`,
`IZANAGI_PRIMARY_MODE`, and `IZANAGI_PRIMARY_SCALE` only when needed.

Desktop daemons run as user systemd services. This prevents duplicate processes and
keeps restart behavior consistent. Run `systemctl --user status 'izanagi-*'` to inspect them.

## Keybinds (`SUPER` = Windows Key)

- `SUPER + Space` — fuzzel Launcher
- `SUPER + W` — Wallpaper Picker
- `SUPER + V` — [cliphist](https://github.com/sentriz/cliphist) Clipboard History
- `SUPER + K` — Keybinds Menu
- `ALT + Tab` / `ALT + SHIFT + Tab` — Live Window Switcher
- `SUPER + Tab` / `SUPER + SHIFT + Tab` — [Hyprspace](https://github.com/KZDKM/Hyprspace) Workspace Overview
- `SUPER + Return` — [Ghostty](https://github.com/ghostty-org/ghostty) Terminal
- `SUPER + E` — [Luciole](https://github.com/noctalia-dev/luciole) File Manager
- `SUPER + B` — [Helium Browser](https://github.com/imputnet/helium-linux)
- `SUPER + L` — Lock Screen (`WlSessionLock` + PAM)
- `SUPER + Q` — Close Active Window
- `SUPER + C` — Toggle Floating
- `SUPER + F` / `SUPER + SHIFT + F` — Toggle Borderless Fullscreen (keeps app UI) / True Client Fullscreen
- `SUPER + D` — Show/Hide Desktop Windows
- `SUPER + SHIFT + M` — Open 2nd Monitor Device Picker (`HEADLESS` + [wayvnc](https://github.com/any1/wayvnc))
- `ALT + R` (inside [scrcpy](https://github.com/Genymobile/scrcpy)) — Toggle Android Portrait / Landscape
- `Print` / `Shift + Print` — Region / Fullscreen Screenshot

## Games

Use `game-run` per process. It adds `gamemoderun` and idle inhibition when available,
and enables NVIDIA PRIME variables only when NVIDIA is detected. It never changes
Hyprland effects or the global power profile.

```bash
game-run <command> [args...]
```

## Virtual monitor security

The virtual monitor listens on `127.0.0.1` by default. Android USB reverse works
without exposing VNC on the LAN. Use `--listen=<address>` only on a trusted network
with firewall and authentication controls.

## Hyprland Plugins (`hyprpm`)

Installed automatically by `install.sh`:
- **[Hyprspace](https://github.com/KZDKM/Hyprspace)** — Workspace overview (`SUPER + Tab`)
- **[hypr-edgehover](https://github.com/gfhdhytghd/hypr-edgehover)** — Edge hover passthrough
- **[HyprCapture](https://github.com/gfhdhytghd/HyprCapture)** — Screenshot editor & screen recording (`Print`, `ALT + Print`)
- **[confined-floats](https://github.com/mennemann/hyprland-confined-floats)** — Confine floating windows inside workarea

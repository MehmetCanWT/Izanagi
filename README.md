# Izanagi

**Hyprland 0.57+ (Native Lua)** + **Quickshell (QtQuick/QML)** + **Matugen (Material You 3)** dotfiles.

## Directory Structure

```text
Izanagi/
├── config/
│   ├── fontconfig/         # 0xProto Nerd Font defaults
│   ├── ghostty/            # Ghostty terminal + dynamic Matugen palette
│   ├── gtk-3.0/            # GTK 3 settings + dynamic Matugen colors (`adw-gtk3-dark`)
│   ├── gtk-4.0/            # GTK 4 / libadwaita settings + dynamic Matugen colors
│   ├── hypr/               # Modular Hyprland Lua config, hypridle, hyprpaper & scripts
│   ├── matugen/            # Material You 3 templates (Quickshell, Hyprland, Ghostty, GTK, Luciole)
│   ├── nbfc/               # nbfc-linux active settings & Acer Nitro AN515-57 custom fan curve
│   ├── quickshell/         # Modular QML shell (`components/`, `bar/`, `menus/`, `overlays/`, `widgets/`)
│   ├── rustfetch/          # System fetch config & logos
│   └── swayimg/            # Lightweight Wayland image viewer config (60% WASD)
├── scripts/
│   ├── apply-wallpaper     # Hyprpaper + vibrant Matugen theme applier
│   ├── game-mode           # Smart Game Mode (disable blur/anim + performance profile)
│   ├── game-run            # NVIDIA PRIME + Vulkan + Smart Game Mode + idle inhibit
│   ├── phone-mirror        # Low-latency Android scrcpy mirror (AMOLED screen-off guard)
│   └── virtual-monitor     # Hyprland headless display + WayVNC (phone/tablet 2nd screen)
├── assets/
│   ├── fonts/              # 0xProto Nerd Font
│   └── wallpapers/         # Bundled wallpapers
└── install.sh              # Setup & symlink script
```

## Quickshell Modules

- **Bar:** Date/time (Calendar & MPRIS), open workspaces, System Tray (`QsMenuAnchor`), Volume/Brightness/Wi-Fi/Bluetooth/Battery/Power.
- **Launcher (`SUPER + Space`):** Live app search & launch (`DesktopEntries`).
- **WallpaperPicker (`SUPER + W`):** Infinite horizontal carousel (`A`/`D`, `←`/`→`, `Space`/`Enter`) + vibrant Matugen theming.
- **ClipboardMenu (`SUPER + V`):** Searchable `cliphist` history with image thumbnail previews.
- **KeybindsMenu (`SUPER + K`):** Live searchable overview parsed from `keybinds.lua`.
- **Control Menus:** Wi-Fi (`nmcli`), Bluetooth (`bluetoothctl`), Audio (`wpctl` sink/mic), Brightness, Battery (`powerprofilesctl` + Acer Nitro 80% lock), Calendar + MPRIS, Power (`Lock`/`Reboot`/`Shutdown`).
- **OSD & Notifications:** Native `NotificationServer` (bottom-right) + Volume/Brightness OSD.
- **Desktop Widgets (`WlrLayer.Bottom`):** Minimal Clock & Date, Now Playing (MPRIS + `sonata:motionArtUrl` MP4 cover + 5-line smooth synced lyrics), Phone Battery (KDE Connect), System Monitor (CPU + Temp / GPU + Temp / RAM).
- **Session & Switcher:** Quickshell Lock Screen (`SUPER + L` via `WlSessionLock` + PAM), Windows-style live `ScreencopyView` Window Switcher (`ALT + Tab`).

## Installation

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

## Keybinds (`SUPER` = Windows Key)

- `SUPER + Space` — Quickshell Launcher
- `SUPER + W` — Quickshell Wallpaper Picker
- `SUPER + V` — Quickshell Clipboard History
- `SUPER + K` — Quickshell Keybinds Menu
- `ALT + Tab` / `ALT + SHIFT + Tab` — Live Window Switcher
- `SUPER + Tab` / `SUPER + SHIFT + Tab` — Hyprspace Workspace Overview
- `SUPER + Return` — Ghostty Terminal
- `SUPER + E` — Luciole File Manager
- `SUPER + B` — Zen Browser
- `SUPER + L` — Quickshell Lock Screen (`WlSessionLock` + PAM)
- `SUPER + Q` — Close Open Shell Overlay or Active Window
- `SUPER + C` — Toggle Floating
- `SUPER + F` — Toggle Fullscreen
- `SUPER + D` — Show/Hide Desktop Windows
- `SUPER + G` — Toggle Smart Game Mode (no blur/anim + Performance)
- `SUPER + M` — Android Phone/Tablet Mirror (`scrcpy`, AMOLED screen off)
- `SUPER + SHIFT + M` — Toggle Virtual 2nd Monitor (`HEADLESS` + `wayvnc`)
- `Print` / `Shift + Print` — Region / Fullscreen Screenshot

## Hyprland Plugins (`hyprpm`)

Installed automatically by `install.sh`:
- **Hyprspace** (`KZDKM/Hyprspace`) — Workspace overview (`SUPER + Tab`)
- **hypr-edgehover** (`gfhdhytghd/hypr-edgehover`) — Edge hover passthrough
- **HyprCapture** (`gfhdhytghd/HyprCapture`) — Screenshot editor & screen recording (`Print`, `ALT + Print`)
- **confined-floats** (`mennemann/hyprland-confined-floats`) — Confine floating windows inside workarea

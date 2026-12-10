# Izanagi

**[Hyprland](https://github.com/hyprwm/Hyprland) 0.57+ (Native Lua)** + **[Quickshell](https://git.outfoxxed.me/quickshell/quickshell) (QtQuick/QML)** + **[Matugen](https://github.com/InioX/matugen) (Material You 3)** dotfiles.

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
│   ├── phone-rotate        # Portrait/Landscape rotation toggle for mirrored scrcpy devices
│   └── virtual-monitor     # Hyprland headless display + WayVNC (phone/tablet 2nd screen)
├── assets/
│   ├── fonts/              # 0xProto Nerd Font
│   └── wallpapers/         # Bundled wallpapers
└── install.sh              # Setup & symlink script
```

## Core Stack & External Projects

- **Compositor & Core Daemons:** [Hyprland](https://github.com/hyprwm/Hyprland), [hyprpaper](https://github.com/hyprwm/hyprpaper), [hypridle](https://github.com/hyprwm/hypridle), [hyprsunset](https://github.com/hyprwm/hyprsunset), [Quickshell](https://git.outfoxxed.me/quickshell/quickshell), [Matugen](https://github.com/InioX/matugen)
- **Terminal & Fetch:** [Ghostty](https://github.com/ghostty-org/ghostty), [rustfetch](https://github.com/MehmetCanWT/rustfetch) (auto-installed by `install.sh` + custom logo/config under `config/rustfetch/`)
- **Apps & Styling:** [Luciole](https://github.com/noctalia-dev/luciole), [Helium Browser](https://github.com/imputnet/helium-linux), [swayimg](https://github.com/artemsen/swayimg), [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [0xProto](https://github.com/0xType/0xProto) ([Nerd Fonts](https://github.com/ryanoasis/nerd-fonts))
- **Utilities & Fan Control:** [cliphist](https://github.com/sentriz/cliphist), [KDE Connect](https://kdeconnect.kde.org/), [nbfc-linux](https://github.com/nbfc-linux/nbfc-linux), [scrcpy](https://github.com/Genymobile/scrcpy), [wayvnc](https://github.com/any1/wayvnc)

## Quickshell Modules

- **Bar:** Date/time (Calendar & MPRIS), open workspaces, System Tray (`QsMenuAnchor`), Volume/Brightness/Wi-Fi/Bluetooth/Battery/Power.
- **Launcher (`SUPER + Space`):** Live app search & launch (`DesktopEntries`).
- **WallpaperPicker (`SUPER + W`):** Infinite horizontal carousel (`A`/`D`, `←`/`→`, `Space`/`Enter`) + vibrant [Matugen](https://github.com/InioX/matugen) theming via [hyprpaper](https://github.com/hyprwm/hyprpaper).
- **ClipboardMenu (`SUPER + V`):** Searchable [cliphist](https://github.com/sentriz/cliphist) history with image thumbnail previews.
- **KeybindsMenu (`SUPER + K`):** Live searchable overview parsed from `keybinds.lua`.
- **CastMenu (Phone/Tablet Widget & `SUPER + SHIFT + M`):** Device picker with [scrcpy](https://github.com/Genymobile/scrcpy) mirror (AMOLED screen-off guard + PC audio) and [wayvnc](https://github.com/any1/wayvnc) wireless/USB 2nd monitor + orientation controls.
- **Control Menus:** Wi-Fi (`nmcli`), Bluetooth (`bluetoothctl`), Audio (`wpctl` sink/mic), Brightness ([hyprsunset](https://github.com/hyprwm/hyprsunset) Night Light), Battery (`powerprofilesctl` + Acer Nitro 80% lock + Smart Game Mode), Calendar + MPRIS, Power (`Lock`/`Reboot`/`Shutdown`).
- **OSD & Notifications:** Native `NotificationServer` (bottom-right) + Volume/Brightness OSD.
- **Desktop Widgets (`WlrLayer.Bottom`):** Minimal Clock & Date, Now Playing (MPRIS + [sonata](https://github.com/MehmetCanWT/sonata) `motionArtUrl` MP4 cover + 5-line smooth synced lyrics), Phone Battery ([KDE Connect](https://kdeconnect.kde.org/)) + Mirror/2nd Screen shortcuts, System Monitor (CPU + Temp / GPU + Temp / RAM).
- **Session & Switcher:** [Quickshell](https://git.outfoxxed.me/quickshell/quickshell) Lock Screen (`SUPER + L` via `WlSessionLock` + PAM), Windows-style live `ScreencopyView` Window Switcher (`ALT + Tab`).

## Installation

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

## Keybinds (`SUPER` = Windows Key)

- `SUPER + Space` — [Quickshell](https://git.outfoxxed.me/quickshell/quickshell) Launcher
- `SUPER + W` — Wallpaper Picker
- `SUPER + V` — [cliphist](https://github.com/sentriz/cliphist) Clipboard History
- `SUPER + K` — Keybinds Menu
- `ALT + Tab` / `ALT + SHIFT + Tab` — Live Window Switcher
- `SUPER + Tab` / `SUPER + SHIFT + Tab` — [Hyprspace](https://github.com/KZDKM/Hyprspace) Workspace Overview
- `SUPER + Return` — [Ghostty](https://github.com/ghostty-org/ghostty) Terminal
- `SUPER + E` — [Luciole](https://github.com/noctalia-dev/luciole) File Manager
- `SUPER + B` — [Helium Browser](https://github.com/imputnet/helium-linux)
- `SUPER + L` — Lock Screen (`WlSessionLock` + PAM)
- `SUPER + Q` — Close Open Shell Overlay or Active Window
- `SUPER + C` — Toggle Floating
- `SUPER + F` / `SUPER + SHIFT + F` — Toggle Borderless Fullscreen (keeps app UI) / True Client Fullscreen
- `SUPER + D` — Show/Hide Desktop Windows
- `SUPER + G` — Toggle Smart Game Mode (no blur/anim + Performance)
- `SUPER + SHIFT + M` — Open 2nd Monitor Device Picker (`HEADLESS` + [wayvnc](https://github.com/any1/wayvnc))
- `ALT + R` (inside [scrcpy](https://github.com/Genymobile/scrcpy)) — Toggle Android Portrait / Landscape
- `Print` / `Shift + Print` — Region / Fullscreen Screenshot

## Hyprland Plugins (`hyprpm`)

Installed automatically by `install.sh`:
- **[Hyprspace](https://github.com/KZDKM/Hyprspace)** — Workspace overview (`SUPER + Tab`)
- **[hypr-edgehover](https://github.com/gfhdhytghd/hypr-edgehover)** — Edge hover passthrough
- **[HyprCapture](https://github.com/gfhdhytghd/HyprCapture)** — Screenshot editor & screen recording (`Print`, `ALT + Print`)
- **[confined-floats](https://github.com/mennemann/hyprland-confined-floats)** — Confine floating windows inside workarea

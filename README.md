# Izanagi

**Hyprland `0.57+` (Native Lua)** + **Quickshell (`quickshell-git`)** + **Matugen `v4.2`** desktop dotfiles.

## Directory Structure

```text
Izanagi/
├── config/
│   ├── fontconfig/         # 0xProto Nerd Font defaults
│   ├── ghostty/            # Ghostty terminal (Matugen config-file = ?theme.ghostty)
│   ├── gtk-3.0/            # GTK 3 settings + Matugen colors.css (adw-gtk3)
│   ├── gtk-4.0/            # GTK 4 / libadwaita settings + Matugen :root CSS vars
│   ├── hypr/               # Modular Hyprland Lua configs (incl. gamemode.lua), hyprlock, hypridle, hyprtoolkit, scripts
│   ├── mangohud/           # Minimal horizontal RTX 3050 dGPU MangoHud overlay
│   ├── matugen/            # Dynamic M3 palette templates (Quickshell, Hyprland, Hyprlock, Hyprtoolkit, Ghostty, GTK3/4, Luciole)
│   ├── nbfc/               # Acer Nitro AN515-57 fan curve (DMI-guarded in install.sh)
│   ├── quickshell/         # Modular Bar, lazy-tab ControlCenter (home/, services/), NowPlaying, Launcher, Dock, overlays & widgets
│   ├── bloodfetch/         # System fetch config & logos
│   ├── swayimg/            # Wayland image viewer v5.7+ Lua config
│   ├── systemd/            # logind lid-ignore override
│   └── xdg-desktop-portal/ # hyprland-portals.conf routing (hyprland/luciole/gnome-keyring/gtk)
├── scripts/
│   ├── apex9/ & apex9-rgb  # Modular SteelSeries Apex 9 Mini per-key RGB & Matugen sync
│   ├── apply-wallpaper     # Instant hyprpaper + 256px thumb cache + Matugen (--seed/--scheme/--contrast/--mode/--retheme)
│   ├── pick-color          # hyprpicker + Quickshell OSD swatch preview
│   ├── wp-colors           # Fast matugen --show-source-colors JSON extractor (shared thumb cache)
│   ├── game-run            # Per-process GameMode + NTSYNC + PRIME offload + MangoHud trace
│   ├── izanagi-game-profile # Per-game compositor profiles and trace preference
│   └── izanagi-game-report  # Live GPU/thermal and latest MangoHud session summary
├── assets/
│   ├── fonts/              # 0xProto Nerd Font
│   └── wallpapers/         # Bundled wallpapers
└── install.sh              # Setup & symlink script
```

## Quickshell Components

- **Top Bar (`bar/`):**
  - Left: workspace pills (`40×20` active pill, `20×20` occupied circle)
  - Center: **`BarIsland`** — switches automatically between idle clock, native `Quickshell.Services.Mpris` media control (`Title · Artist`, album art, live waveform, prev/play-pause/next), and Game Mode HUD (`GAME | actual refresh rate/profile | <temp>°C <util>%`)
  - Right: `REC` (click stops `wf-recorder`) / active mic privacy indicator, expandable tray with persistent pinning (`~/.local/state/izanagi/tray_pinned.json`), status capsule (volume, brightness, WiFi, Bluetooth, battery), notifications bell + unread dot, power button
  - **Direct bar right-clicks:** volume = mute · brightness = Night Light · WiFi = radio · Bluetooth = power · battery = Caffeine · bell = DND
  - **Game Center:** per-game Stable / Adaptive Sync / Low Latency / HDR profiles, live GPU/CPU thermals and VRAM headroom, MangoHud frame trace and latest session summary
- **Control Center (`menus/ControlCenter.qml` + lazy-loaded `menus/cc/*.qml`):**
  - 11 lazy-loaded tabs: `Home`, `Power` (Lock / Log Out / Reboot / Shutdown), `Audio` (with `pactl` Output/Input device pickers), `Display` (brightness, `hyprsunset`, connected monitors & Extend/Mirror/Internal/External switcher), **`Palette`** (Matugen 4.2 seed swatches, scheme, contrast, Dark/Smart/Light mode), **`Game Center`** (per-game pacing/HDR profiles, thermals, VRAM headroom, MangoHud session traces), `System`, `WiFi`, `Bluetooth`, `Calendar`, `Notifications`
  - Clean adaptive **Dark & Light** Material You surfaces (`Theme.isDarkPalette`)
- **Command Palette (`overlays/Launcher.qml`):**
  - `Apps`, `> Actions`, `= Calc`, `@ Windows`, `# Colors` prefix modes (`Tab` or prefix)
- **Wallpaper Picker (`overlays/WallpaperPicker.qml`):**
  - Zero-text, zero-category, double-buffered crossfade carousel controlled via **WASD** (`A`/`D` navigate, `W`/`S` switch card/seed dot row, `Enter`/`Space` apply, `Esc` close)
- **Notifications (`overlays/Notifications.qml`):**
  - App-grouped history with `×N` badge + **Gaming Quiet Queue** (holds non-critical toasts during Game Mode and shows one summary on exit)
- **Polkit Agent (`overlays/PolkitOverlay.qml`):**
  - Built-in `Quickshell.Services.Polkit` GUI authentication dialog matching active Dark/Light theme
- **Dock & Widgets:**
  - Auto-hide `dock/Dock.qml` (`HoverHandler`, `1.25×` magnification), `DesktopClock`, `DesktopSysMon`, `DesktopMusic`

## Keybinds (`SUPER`)

| Keys | Action |
|---|---|
| `SUPER + Space` | Command Palette Launcher |
| `SUPER + Return` | Ghostty |
| `SUPER + E` | Luciole (tiled) |
| `SUPER + B` | Helium Browser |
| `SUPER + W` | Wallpaper picker (WASD, zero-text) |
| `SUPER + V` | Clipboard history |
| `SUPER + K` | Flat 4-column Keybinds sheet |
| `SUPER + I` / `N` / `Escape` | Control Center (`home` / `notifications` / `power`) |
| `SUPER + ALT + G` | Toggle Game Mode (also auto-activates on fullscreen games) |
| `SUPER + L` | Lock screen |
| `SUPER + F` / `SHIFT + F` | Smart / true fullscreen |
| `SUPER + Q` / `C` / `P` / `J` | Close / floating / pseudo / toggle split |
| `SUPER + D` / `S` / `SHIFT + S` | Show desktop / scratchpad toggle / move to scratchpad |
| `SUPER + Arrows` / `ALT + WASD` | Focus directional (`SHIFT + Arrows` swap) |
| `SUPER + 1..0` / `SHIFT + 1..0` | Switch / move workspace 1–10 |
| `Print` / `SHIFT + Print` | Screenshot region / fullscreen |
| `XF86Audio*` / `XF86MonBrightness*` | Volume, media, brightness (works while locked) |

## Install

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

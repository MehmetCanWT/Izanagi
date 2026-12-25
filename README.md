# Izanagi

**Hyprland `0.57+` (Native Lua)** + **Quickshell (`quickshell-git`)** + **Matugen `v4.2`** desktop dotfiles.

## Directory Structure

```text
Izanagi/
├── config/
│   ├── fontconfig/   # 0xProto Nerd Font defaults
│   ├── ghostty/      # Ghostty terminal (Matugen config-file = ?theme.ghostty)
│   ├── gtk-3.0/      # GTK 3 settings + Matugen colors.css (breeze-dark icons)
│   ├── gtk-4.0/      # GTK 4 / libadwaita settings + Matugen colors.css
│   ├── hypr/         # Hyprland Lua modules, hyprlock (Matugen), hypridle, scripts
│   ├── matugen/      # Dynamic M3 palette templates (Quickshell, Hyprland, Hyprlock, Ghostty, GTK, Luciole)
│   ├── nbfc/         # Acer Nitro AN515-57 fan curve (DMI-guarded in install.sh)
│   ├── quickshell/   # Top bar, unified ControlCenter, auto-hide Dock, glass notifications, overlays & widgets
│   ├── rustfetch/    # System fetch config & logos
│   ├── swayimg/      # Wayland image viewer config
│   └── systemd/      # logind lid-ignore override
├── scripts/
│   ├── apply-wallpaper # Instant hyprpaper switch + async 128px vipsthumbnail Matugen v4 extraction
│   └── game-run        # Per-process GameMode + idle inhibit + NVIDIA PRIME offload
├── assets/
│   ├── fonts/        # 0xProto Nerd Font
│   └── wallpapers/   # Bundled wallpapers
└── install.sh        # Setup & symlink script
```

## Quickshell Components

- **Top Bar (`bar/`):**
  - Left: `LC_TIME`-aware clock + workspace pills (`40×20` active pill, `20×20` occupied circle)
  - Center: active-workspace taskbar with uniform `18×18` `ClippingRectangle` icons (`Theme.appIcon` resolver) and active dot
  - Right: expandable tray drawer with persistent pin/unpin (`~/.local/state/izanagi/tray_pinned.json` — hover pin badge when expanded, or `Shift+Click` anytime), status capsule (volume, brightness, WiFi, Bluetooth, battery), outlined notifications bell + unread dot, power button
  - **Direct bar right-clicks:** volume = mute · brightness = Night Light · WiFi = radio toggle · Bluetooth = power toggle · battery = Caffeine · bell = DND
- **Unified Control Center (`menus/ControlCenter.qml`):**
  - Centered glass modal (`ExclusionMode.Ignore`, `6px` below bar, `RectangularShadow`, `ClippingRectangle`, M3 Expressive Bezier motion, deferred subprocess refresh)
  - 9 tabs: `Home` (wallpaper hero, live MPRIS card, clock, 2×3 quick toggles), `Power` (battery, power profiles, Caffeine, `Lock` / `Log Out` / `Reboot` / `Shutdown`), `Audio`, `Display` (brightness + `hyprsunset` blue-light filter), `System` (CPU/RAM/GPU/Disk), `WiFi` (`nmcli`), `Bluetooth` (`bluetoothctl`), `Calendar`, `Notifications`
- **Dock (`dock/Dock.qml`):**
  - Smart auto-hide bottom dock (`8px` bottom hotzone, `HoverHandler` so hovering icons never dismisses it, `14px` bottom margin, `1.25×` `SpringAnimation` magnification, launcher button + active-workspace windows)
- **Notifications (`overlays/Notifications.qml`):**
  - Glass toast cards matched to Control Center with rounded thumbnail, accent strip, SDF shadow, and M3 slide-in (owned via `org.freedesktop.Notifications`; `mako` killed on startup)
- **Desktop Widgets (`widgets/`):**
  - `DesktopClock`, `DesktopSysMon`, `DesktopMusic` (Sonata `now_playing.json` + synced lyrics + native FFmpeg `mp4` cover; `printErrors: false` when Sonata is closed)

## Keybinds (`SUPER`)

| Keys | Action |
|---|---|
| `SUPER + Space` | Launcher |
| `SUPER + Return` | Ghostty |
| `SUPER + E` | Luciole (tiled) |
| `SUPER + B` | Helium Browser |
| `SUPER + W` | Wallpaper picker |
| `SUPER + V` | Clipboard history |
| `SUPER + K` | Keybinds menu |
| `SUPER + I` | Control Center (`home`) |
| `SUPER + N` | Control Center (`notifications`) |
| `SUPER + Escape` | Control Center (`power` / Lock / Log Out / Reboot / Shutdown) |
| `SUPER + L` | Lock screen |
| `SUPER + F` / `SHIFT + F` | Smart fullscreen (browser maximize-to-edges) / true fullscreen |
| `SUPER + Q` / `C` / `P` / `J` | Close / floating / pseudo / toggle split |
| `SUPER + D` / `S` / `SHIFT + S` | Show desktop / scratchpad toggle / move to scratchpad |
| `SUPER + Arrows` / `ALT + WASD` | Focus directional (`SHIFT + Arrows` swap) |
| `SUPER + 1..0` / `SHIFT + 1..0` | Switch / move workspace 1–10 |
| `Print` / `SHIFT + Print` | Screenshot region / fullscreen |
| `XF86Audio*` / `XF86MonBrightness*` | Volume, media, brightness (works while locked) |

## Dynamic Theme (`Matugen v4.2`)

Every wallpaper change via `apply-wallpaper <path>` updates `hyprpaper` immediately and extracts colors asynchronously from a `128px` `vipsthumbnail` (`--source-color-index 0 --resize-filter nearest`):

- `~/.config/quickshell/colors.json` (hot-reloaded via `FileView`)
- `~/.config/hypr/configs/theme.lua` (`hyprctl reload`)
- `~/.config/hypr/hyprlock-colors.conf`
- `~/.config/ghostty/theme.ghostty` (`SIGUSR2`)
- `~/.config/gtk-3.0/colors.css` & `~/.config/gtk-4.0/colors.css`
- `~/.config/luciole/colors.toml`

## Requirements & Notes

- **Secret Service:** `gnome-keyring` + `libsecret` (started via SDDM PAM and idempotently in `autostart.lua`; replaces `kwallet`).
- **Quickshell & Qt:** Use `aur/quickshell-git` (e.g., `paru -S aur/quickshell-git`) if the repo `quickshell` binary lags behind a `qt6-base` minor update. Avoid `cachyos/noctalia-qs`.
- **Notifications:** Remove `mako` (`sudo pacman -Rns mako`) if D-Bus auto-activation tries to claim `org.freedesktop.Notifications`.
- **Icons:** Keep `breeze-icons` explicitly installed (`sudo pacman -D --asexplicit breeze-icons`) for GTK `breeze-dark`.

## Install

```bash
git clone https://github.com/MehmetCanWT/Izanagi.git ~/Code/Izanagi
cd ~/Code/Izanagi && ./install.sh
```

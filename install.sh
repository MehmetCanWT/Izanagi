#!/usr/bin/env bash
set -euo pipefail

# ===================================================================
# Izanagi Setup & Installation Script (Hyprland + Quickshell + Matugen)
# ===================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "==> Setting up Izanagi from: $SCRIPT_DIR"

mkdir -p "$HOME/.local/bin" "$HOME/.config"

PKGS=(
    hyprland quickshell matugen hyprlock hypridle hyprpaper hyprsunset hyprpicker
    adw-gtk-theme breeze-icons swayimg jq cliphist wl-clipboard brightnessctl playerctl
    grim slurp wf-recorder gamemode mangohud libvips imagemagick power-profiles-daemon
    gnome-keyring libsecret gcr-4 xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
)
if command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed "${PKGS[@]}"
else
    echo "!! pacman not found; install manually: ${PKGS[*]}" >&2
fi

# Symlink wallpapers dir into repo so new wallpapers stay auto-synced
WP_DEST="$HOME/Pictures/Wallpapers"
mkdir -p "$HOME/Pictures" "$SCRIPT_DIR/assets/wallpapers"
if [ -d "$WP_DEST" ] && [ ! -L "$WP_DEST" ]; then
    echo "==> Merging existing $WP_DEST into repo..."
    cp -n "$WP_DEST/"* "$SCRIPT_DIR/assets/wallpapers/" 2>/dev/null || true
    rm -rf "$WP_DEST"
fi
ln -sfn "$SCRIPT_DIR/assets/wallpapers" "$WP_DEST"
echo "==> Linked $WP_DEST -> $SCRIPT_DIR/assets/wallpapers"

# Install bundled fonts (0xProto Nerd Font)
if [ -d "$SCRIPT_DIR/assets/fonts" ]; then
    echo "==> Installing bundled fonts to ~/.local/share/fonts..."
    mkdir -p "$HOME/.local/share/fonts"
    cp -rf "$SCRIPT_DIR/assets/fonts/"* "$HOME/.local/share/fonts/"
    command -v fc-cache >/dev/null 2>&1 && fc-cache -f || true
fi

# Install helper scripts & Python helper packages
for script in game-run izanagi-game-profile izanagi-game-report apply-wallpaper wp-colors pick-color apex9-rgb; do
    if [ -f "$SCRIPT_DIR/scripts/$script" ]; then
        install -Dm755 "$SCRIPT_DIR/scripts/$script" "$HOME/.local/bin/$script"
    fi
done
if [ -d "$SCRIPT_DIR/scripts/apex9" ]; then
    mkdir -p "$HOME/.local/lib/izanagi/apex9"
    cp -f "$SCRIPT_DIR/scripts/apex9/"*.py "$HOME/.local/lib/izanagi/apex9/"
fi

# Keep laptop awake when lid closes (only on systems with a lid/battery)
if [ -d /proc/acpi/button/lid ] && [ -f "$SCRIPT_DIR/config/systemd/logind.conf.d/90-izanagi-lid.conf" ]; then
    sudo install -Dm644 "$SCRIPT_DIR/config/systemd/logind.conf.d/90-izanagi-lid.conf" \
        /etc/systemd/logind.conf.d/90-izanagi-lid.conf
    sudo systemctl reload systemd-logind
fi

link_config() {
    local src="$1" dst="$2"
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        echo "==> Backing up existing $dst to ${dst}.bak"
        mv "$dst" "${dst}.bak"
    fi
    ln -sfn "$src" "$dst"
    echo "==> Linked $dst -> $src"
}

echo "==> Linking configs..."
link_config "$SCRIPT_DIR/config/fontconfig" "$HOME/.config/fontconfig"
link_config "$SCRIPT_DIR/config/bloodfetch" "$HOME/.config/bloodfetch"
link_config "$SCRIPT_DIR/config/swayimg"    "$HOME/.config/swayimg"
link_config "$SCRIPT_DIR/config/hypr"       "$HOME/.config/hypr"
link_config "$SCRIPT_DIR/config/quickshell" "$HOME/.config/quickshell"
link_config "$SCRIPT_DIR/config/matugen"    "$HOME/.config/matugen"
link_config "$SCRIPT_DIR/config/mangohud"   "$HOME/.config/MangoHud"

mkdir -p "$HOME/.config/ghostty" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" "$HOME/.config/luciole" "$HOME/.config/xdg-desktop-portal"
link_config "$SCRIPT_DIR/config/ghostty/config.ghostty" "$HOME/.config/ghostty/config.ghostty"
link_config "$SCRIPT_DIR/config/gtk-3.0/settings.ini"   "$HOME/.config/gtk-3.0/settings.ini"
link_config "$SCRIPT_DIR/config/gtk-3.0/gtk.css"        "$HOME/.config/gtk-3.0/gtk.css"
link_config "$SCRIPT_DIR/config/gtk-4.0/settings.ini"   "$HOME/.config/gtk-4.0/settings.ini"
link_config "$SCRIPT_DIR/config/gtk-4.0/gtk.css"        "$HOME/.config/gtk-4.0/gtk.css"
link_config "$SCRIPT_DIR/config/xdg-desktop-portal/hyprland-portals.conf" "$HOME/.config/xdg-desktop-portal/hyprland-portals.conf"

# Enable power-profiles-daemon, GNOME Keyring user sockets, and NVIDIA sleep services when applicable
if command -v systemctl >/dev/null 2>&1; then
    sudo systemctl enable --now power-profiles-daemon >/dev/null 2>&1 || true
    systemctl --user enable --now gnome-keyring-daemon.socket >/dev/null 2>&1 || true
    systemctl --user enable --now gcr-ssh-agent.socket >/dev/null 2>&1 || true
    if lspci 2>/dev/null | grep -qi nvidia; then
        sudo systemctl enable nvidia-suspend nvidia-hibernate nvidia-resume >/dev/null 2>&1 || true
    fi
fi

if command -v xdg-mime >/dev/null 2>&1 && [ -f /usr/share/applications/swayimg.desktop ]; then
    xdg-mime default swayimg.desktop image/png image/jpeg image/webp image/gif image/bmp image/tiff image/avif image/jxl || true
fi
if command -v xdg-mime >/dev/null 2>&1 && [ -f /usr/share/applications/helium.desktop ]; then
    BROWSER= xdg-settings set default-web-browser helium.desktop || true
    xdg-mime default helium.desktop x-scheme-handler/http x-scheme-handler/https text/html || true
fi

# Install NBFC fan curve ONLY on Acer Nitro AN515-57
if [ -d "$SCRIPT_DIR/config/nbfc" ] && command -v nbfc >/dev/null 2>&1; then
    if grep -qi "AN515-57" /sys/class/dmi/id/product_name 2>/dev/null; then
        echo "==> Installing NBFC config for Acer Nitro AN515-57..."
        sudo mkdir -p /etc/nbfc/configs
        sudo cp -f "$SCRIPT_DIR/config/nbfc/nbfc.json" /etc/nbfc/nbfc.json
        sudo cp -f "$SCRIPT_DIR/config/nbfc/configs/"*.json /etc/nbfc/configs/
        sudo systemctl enable --now nbfc_service || true
    else
        echo "==> Skipping NBFC profile (not Acer Nitro AN515-57)."
    fi
fi

echo "==> Izanagi installation complete!"

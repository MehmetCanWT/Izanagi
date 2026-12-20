#!/usr/bin/env bash
set -euo pipefail

# ===================================================================
# Izanagi Setup & Installation Script (Umbriel + Noctalia)
# ===================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "==> Setting up Izanagi from: $SCRIPT_DIR"

mkdir -p "$HOME/.local/bin" "$HOME/.config"

for pkg in adw-gtk-theme swayimg jq cliphist wl-clipboard brightnessctl playerctl ffmpeg python scrcpy android-tools wayvnc gamemode; do
    if ! command -v "$pkg" >/dev/null 2>&1 && ! pacman -Qi "$pkg" >/dev/null 2>&1; then
        if command -v pacman >/dev/null 2>&1; then
            echo "==> Installing $pkg via pacman..."
            sudo pacman -S --needed "$pkg"
        else
            echo "!! '$pkg' not found. Please install $pkg manually." >&2
        fi
    fi
done

# Sync bundled wallpapers
WP_DEST="$HOME/Pictures/Wallpapers"
mkdir -p "$WP_DEST"
if [ -d "$SCRIPT_DIR/assets/wallpapers" ]; then
    echo "==> Copying bundled wallpapers to $WP_DEST..."
    cp -n "$SCRIPT_DIR/assets/wallpapers/"* "$WP_DEST/" 2>/dev/null || true
fi

# Install bundled fonts (0xProto Nerd Font)
if [ -d "$SCRIPT_DIR/assets/fonts" ]; then
    echo "==> Installing bundled fonts to ~/.local/share/fonts..."
    mkdir -p "$HOME/.local/share/fonts"
    cp -rf "$SCRIPT_DIR/assets/fonts/"* "$HOME/.local/share/fonts/"
    command -v fc-cache >/dev/null 2>&1 && fc-cache -f || true
fi

# Install rustfetch (if not already present)
if ! command -v rustfetch >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/rustfetch" ]; then
    echo "==> Installing rustfetch..."
    curl -fsSL https://raw.githubusercontent.com/MehmetCanWT/rustfetch/main/install.sh | NONINTERACTIVE=1 bash || true
fi

# Install helper scripts
for script in game-run phone-mirror phone-rotate phone-second-screen virtual-monitor; do
    if [ -f "$SCRIPT_DIR/scripts/$script" ]; then
        install -Dm755 "$SCRIPT_DIR/scripts/$script" "$HOME/.local/bin/$script"
    fi
done

# Keep the laptop running when the lid closes, on battery or external power.
sudo install -Dm644 "$SCRIPT_DIR/config/systemd/logind.conf.d/90-izanagi-lid.conf" \
    /etc/systemd/logind.conf.d/90-izanagi-lid.conf
sudo systemctl reload systemd-logind

link_config() {
    local src="$1"
    local dst="$2"

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        echo "==> Backing up existing $dst to ${dst}.bak"
        mv "$dst" "${dst}.bak"
    fi
    ln -sfn "$src" "$dst"
    echo "==> Linked $dst -> $src"
}

echo "==> Linking configs..."
link_config "$SCRIPT_DIR/config/fontconfig" "$HOME/.config/fontconfig"
link_config "$SCRIPT_DIR/config/rustfetch"  "$HOME/.config/rustfetch"
link_config "$SCRIPT_DIR/config/swayimg"    "$HOME/.config/swayimg"

mkdir -p "$HOME/.config/ghostty"
link_config "$SCRIPT_DIR/config/ghostty/config.ghostty" "$HOME/.config/ghostty/config.ghostty"

mkdir -p "$HOME/.config/noctalia/palettes" "$HOME/.local/share/noctalia/plugins"
link_config "$SCRIPT_DIR/config/noctalia/config.toml"           "$HOME/.config/noctalia/config.toml"
link_config "$SCRIPT_DIR/config/noctalia/palettes/Izanagi.json" "$HOME/.config/noctalia/palettes/Izanagi.json"
link_config "$SCRIPT_DIR/config/noctalia-plugins/izanagi-desktop" "$HOME/.local/share/noctalia/plugins/izanagi-desktop"

mkdir -p "$HOME/.config/umbriel"
link_config "$SCRIPT_DIR/config/umbriel/config.toml"       "$HOME/.config/umbriel/config.toml"
link_config "$SCRIPT_DIR/config/umbriel/toggle-fullscreen" "$HOME/.config/umbriel/toggle-fullscreen"
if [ ! -e "$HOME/.config/umbriel/noctalia.toml" ] && [ -f "$SCRIPT_DIR/config/umbriel/noctalia.toml" ]; then
    cp -f "$SCRIPT_DIR/config/umbriel/noctalia.toml" "$HOME/.config/umbriel/noctalia.toml"
fi

mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" "$HOME/.config/luciole"
link_config "$SCRIPT_DIR/config/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
link_config "$SCRIPT_DIR/config/gtk-3.0/gtk.css"      "$HOME/.config/gtk-3.0/gtk.css"
link_config "$SCRIPT_DIR/config/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
link_config "$SCRIPT_DIR/config/gtk-4.0/gtk.css"      "$HOME/.config/gtk-4.0/gtk.css"

if command -v xdg-mime >/dev/null 2>&1 && [ -f /usr/share/applications/swayimg.desktop ]; then
    xdg-mime default swayimg.desktop image/png image/jpeg image/webp image/gif image/bmp image/tiff image/avif image/jxl || true
fi

if command -v xdg-mime >/dev/null 2>&1 && [ -f /usr/share/applications/helium.desktop ]; then
    BROWSER= xdg-settings set default-web-browser helium.desktop || true
    xdg-mime default helium.desktop x-scheme-handler/http x-scheme-handler/https text/html || true
fi

# Install NBFC fan control profile if nbfc-linux is installed
if [ -d "$SCRIPT_DIR/config/nbfc" ] && command -v nbfc >/dev/null 2>&1; then
    echo "==> Installing NBFC config to /etc/nbfc..."
    sudo mkdir -p /etc/nbfc/configs
    sudo cp -f "$SCRIPT_DIR/config/nbfc/nbfc.json" /etc/nbfc/nbfc.json
    sudo cp -f "$SCRIPT_DIR/config/nbfc/configs/"*.json /etc/nbfc/configs/
    sudo systemctl enable --now nbfc_service || true
fi

echo "==> Izanagi installation complete!"

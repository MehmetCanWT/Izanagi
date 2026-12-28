-- Autostart Applications & Services

hl.on("hyprland.start", function()
    -- Batch one-shot session init into one shell call to cut startup forks
    hl.exec_cmd([[sh -c '
        dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DISPLAY GNOME_KEYRING_CONTROL SSH_AUTH_SOCK
        dbus-update-activation-environment --systemd --all
        if systemctl --user cat gnome-keyring-daemon.socket >/dev/null 2>&1; then
            systemctl --user start gnome-keyring-daemon.socket >/dev/null 2>&1 || true
        elif command -v gnome-keyring-daemon >/dev/null 2>&1; then
            eval "$(gnome-keyring-daemon --start --components=pkcs11,secrets 2>/dev/null)" || true
        fi
        systemctl --user cat gcr-ssh-agent.socket >/dev/null 2>&1 && systemctl --user start gcr-ssh-agent.socket >/dev/null 2>&1 || true
        gsettings set org.gnome.desktop.wm.preferences button-layout ":"
        gsettings set org.gnome.desktop.interface gtk-enable-primary-paste true
        gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
        gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3-dark"
        command -v hyprpm >/dev/null 2>&1 && hyprpm reload -n || true
        command -v apex9-rgb >/dev/null 2>&1 && apex9-rgb restore >/dev/null 2>&1 || true
    ']])
    hl.exec_cmd("sh -c 'command -v hyprpaper >/dev/null 2>&1 && exec hyprpaper'")
    hl.exec_cmd("sh -c 'pkill -x mako 2>/dev/null || true; if [ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ] && grep -qsE \"0x8086|0x1002\" /sys/class/drm/card[0-9]/device/vendor; then export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json; fi; exec quickshell'")
    hl.exec_cmd("sh -c 'command -v hypridle >/dev/null 2>&1 && exec hypridle'")
    hl.exec_cmd("sh -c 'command -v localsend >/dev/null 2>&1 && exec localsend --hidden'")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

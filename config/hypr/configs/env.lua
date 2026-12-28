-- Environment Variables

local d = rawget(_G, "WT_DEFAULTS") or {}

hl.env("BROWSER", d.browser or "helium-browser")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")

hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("HYPRCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Hybrid Intel (i915, eDP-1) + NVIDIA dGPU: keep PRIME/GBM offload scoped to scripts/game-run.
-- To pin GPU order on another machine, set AQ_DRM_DEVICES using /dev/dri/by-path/* in configs/user.lua.
hl.env("__GL_VRR_ALLOWED", "0")

-- GNOME Keyring & Secret Service / SSH agent integration
local runtime = os.getenv("XDG_RUNTIME_DIR") or ""
if runtime ~= "" then
    hl.env("GNOME_KEYRING_CONTROL", runtime .. "/keyring")
    local gcr_ssh = runtime .. "/gcr/ssh"
    local kr_ssh = runtime .. "/keyring/ssh"
    local f = io.open(gcr_ssh, "r")
    if f then
        f:close()
        hl.env("SSH_AUTH_SOCK", gcr_ssh)
    else
        hl.env("SSH_AUTH_SOCK", kr_ssh)
    end
end

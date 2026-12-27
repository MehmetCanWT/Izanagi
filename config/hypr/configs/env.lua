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
hl.env("GTK_THEME", "adw-gtk3-dark")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Hybrid Intel (i915, eDP-1) + NVIDIA dGPU: keep PRIME/GBM offload scoped to scripts/game-run.
-- To pin GPU order on another machine, set AQ_DRM_DEVICES using /dev/dri/by-path/* in configs/user.lua.
hl.env("__GL_VRR_ALLOWED", "0")

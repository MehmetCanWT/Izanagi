-- General, Decoration, Layout & Core Compositor Settings

-- Single source of truth shared with configs/gamemode.lua
IZ_BASE_LOOK = {
    gaps_in          = 5,
    gaps_out         = 10,
    rounding         = 10,
    inactive_opacity = 0.95,
    blur_enabled     = true,
    shadow_enabled   = true,
    allow_tearing    = true,
    vrr              = 2,
}

hl.config({
    general = {
        gaps_in     = IZ_BASE_LOOK.gaps_in,
        gaps_out    = IZ_BASE_LOOK.gaps_out,
        border_size = 2,

        col = {
            active_border   = { colors = { "rgba(89b4faee)", "rgba(cba6f7ee)" }, angle = 45 },
            inactive_border = "rgba(45475aaa)",
        },

        resize_on_border = true,
        allow_tearing    = IZ_BASE_LOOK.allow_tearing,
        layout           = "dwindle",

        snap = {
            enabled      = true,
            respect_gaps = true,
            monitor_gap  = 10,
            window_gap   = 10,
        },
    },

    decoration = {
        rounding         = IZ_BASE_LOOK.rounding,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = IZ_BASE_LOOK.inactive_opacity,

        shadow = {
            enabled      = IZ_BASE_LOOK.shadow_enabled,
            range        = 8,
            render_power = 3,
            color        = 0xaa11111b,
        },

        blur = {
            enabled           = IZ_BASE_LOOK.blur_enabled,
            size              = 5,
            passes            = 2,
            vibrancy          = 0.17,
            new_optimizations = true,
        },
    },

    dwindle = { preserve_split = true },
    master  = { new_status = "master" },

    misc = {
        force_default_wallpaper   = 0,
        disable_hyprland_logo     = true,
        disable_splash_rendering  = true,
        col                       = { splash = 0x00000000 },
        background_color          = 0x11111b,
        middle_click_paste        = true,
        enable_anr_dialog         = false,
        focus_on_activate         = true,
        on_focus_under_fullscreen = 2,
        vrr                       = IZ_BASE_LOOK.vrr, -- fullscreen-only Adaptive Sync (eDP-1 is vrrCapable)
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    render = {
        direct_scanout        = 0,    -- safer on hybrid i915+NVIDIA; test 2 in configs/user.lua
        cm_enabled            = true,
        cm_auto_hdr           = 1,
        send_content_type     = true,
        new_render_scheduling = false,
        async_commit          = false,
    },

    xwayland = { force_zero_scaling = true },

    cursor = {
        no_hardware_cursors = 2, -- auto-disable HW cursor when NVIDIA GPU is present
        no_break_fs_vrr     = 2, -- keep fullscreen VRR pacing stable on cursor movement
    },

    debug = { vfr = true },
})

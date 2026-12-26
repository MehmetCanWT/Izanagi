-- Zero-fork in-process Game Mode toggle (bind: SUPER+ALT+G | hyprctl eval 'IZ_GAMEMODE.toggle()')
local default_base = {
    gaps_in = 5, gaps_out = 10, rounding = 10,
    inactive_opacity = 0.95, blur_enabled = true, shadow_enabled = true,
    allow_tearing = true, vrr = 2,
}
local active = false

local function apply(on)
    local base = rawget(_G, "IZ_BASE_LOOK") or default_base
    active = on
    hl.config({
        animations = { enabled = not on },
        general = {
            gaps_in = on and 0 or base.gaps_in,
            gaps_out = on and 0 or base.gaps_out,
            allow_tearing = on and true or base.allow_tearing,
        },
        decoration = {
            rounding = on and 0 or base.rounding,
            inactive_opacity = on and 1.0 or base.inactive_opacity,
            blur = { enabled = (not on) and base.blur_enabled or false },
            shadow = { enabled = (not on) and base.shadow_enabled or false },
        },
        misc = { vrr = on and 2 or base.vrr },
    })
    local f = io.open("/tmp/izanagi-gamemode", "w")
    if f then f:write(on and "1\n" or "0\n"); f:close() end
    hl.notification.create({ text = on and "Game Mode ON" or "Game Mode OFF", timeout = 2000 })
end

IZ_GAMEMODE = { is_active = function() return active end, apply = apply, toggle = function() apply(not active) end }
return IZ_GAMEMODE

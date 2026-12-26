-- Zero-fork in-process Game Mode (manual: SUPER+ALT+G + auto on fullscreen games)
local default_base = {
    gaps_in = 5, gaps_out = 10, rounding = 10,
    inactive_opacity = 0.95, blur_enabled = true, shadow_enabled = true,
    allow_tearing = true, vrr = 2,
}
local active = false
local manual_on = false
local auto_on = false

local game_classes = {
    "steam_app_", "gamescope", "lutris", "heroic", "minecraft", "prismlauncher", "cs2", "dota2",
}

local function is_game_window(w)
    if not w then return false end
    local c = tostring(w.content_type or w.content or ""):lower()
    if c == "game" or c == "3" then return true end
    local cls = tostring(w.class or w.initial_class or ""):lower()
    for _, pat in ipairs(game_classes) do
        if cls:find(pat, 1, true) then return true end
    end
    return false
end

local function write_state(on)
    local f = io.open("/tmp/izanagi-gamemode", "w")
    if f then f:write(on and "1\n" or "0\n"); f:close() end
end

local function apply(on, is_auto)
    local base = rawget(_G, "IZ_BASE_LOOK") or default_base
    if is_auto then
        auto_on = on
        if manual_on then return end
    else
        manual_on = on
        if not on then auto_on = false end
    end
    local eff = manual_on or auto_on
    if eff == active then return end
    active = eff
    hl.config({
        animations = { enabled = not eff },
        general = {
            gaps_in = eff and 0 or base.gaps_in,
            gaps_out = eff and 0 or base.gaps_out,
            allow_tearing = eff and true or base.allow_tearing,
        },
        decoration = {
            rounding = eff and 0 or base.rounding,
            inactive_opacity = eff and 1.0 or base.inactive_opacity,
            blur = { enabled = (not eff) and base.blur_enabled or false },
            shadow = { enabled = (not eff) and base.shadow_enabled or false },
        },
        misc = { vrr = eff and 2 or base.vrr },
    })
    write_state(eff)
    hl.notification.create({ text = eff and "Game Mode ON" or "Game Mode OFF", timeout = 2000 })
end

-- Auto-enable Game Mode when a game enters fullscreen, restore when exiting
if hl and hl.on then
    pcall(hl.on, "window.fullscreen", function(ev)
        local w = ev and ev.window or ev
        local fs = false
        if type(ev) == "table" and ev.fullscreen ~= nil then
            fs = ev.fullscreen == true or ev.fullscreen == 1 or ev.fullscreen == 2
        elseif w and w.fullscreen ~= nil then
            fs = w.fullscreen == true or w.fullscreen == 1 or w.fullscreen == 2
        end
        if is_game_window(w) then
            apply(fs, true)
        elseif not fs and auto_on then
            apply(false, true)
        end
    end)
end

IZ_GAMEMODE = {
    is_active = function() return active end,
    apply = function(on) apply(on, false) end,
    toggle = function() apply(not manual_on, false) end,
}
return IZ_GAMEMODE

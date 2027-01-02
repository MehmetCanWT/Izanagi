-- Zero-fork in-process Game Mode (manual: SUPER+ALT+G + auto on fullscreen games)
local default_base = {
    gaps_in = 5, gaps_out = 10, rounding = 10,
    inactive_opacity = 0.95, blur_enabled = true, shadow_enabled = true,
    allow_tearing = false, vrr = 0, cm_auto_hdr = 0,
}
local active = false
local manual_on = false
local auto_on = false
local active_profile = "stable"

local profiles = {
    stable = { label = "Stable", vrr = 0, tearing = false, auto_hdr = 0 },
    adaptive = { label = "Adaptive Sync", vrr = 2, tearing = false, auto_hdr = 0 },
    latency = { label = "Low Latency", vrr = 0, tearing = true, auto_hdr = 0 },
    hdr = { label = "HDR", vrr = 0, tearing = false, auto_hdr = 1 },
}

local state_home = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
local state_dir = state_home .. "/izanagi"
local profile_map_path = state_dir .. "/game-profiles.tsv"
local profile_default_path = state_dir .. "/game-profile-default"

local function saved_default_profile()
    local f = io.open(profile_default_path, "r")
    if not f then return "stable" end
    local name = f:read("*l")
    f:close()
    return profiles[name] and name or "stable"
end
active_profile = saved_default_profile()

local function profile_for_window(w)
    if not w then return "stable" end
    local cls = tostring(w.class or w.initial_class or "")
    if cls == "" then return "stable" end
    local f = io.open(profile_map_path, "r")
    if f then
        for line in f:lines() do
            local key, value = line:match("^([^\t]+)\t([a-z%-]+)$")
            if key == cls and profiles[value] then f:close(); return value end
        end
        f:close()
    end
    return saved_default_profile()
end

local game_classes = {
    "steam_app_", "gamescope", "lutris", "heroic", "minecraft", "prismlauncher", "cs2", "dota2", "factorio",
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

local runtime_dir = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
local gamemode_state_path = runtime_dir .. "/izanagi-gamemode"
local game_profile_state_path = runtime_dir .. "/izanagi-game-profile"

local function write_profile_state(name)
    local f = io.open(game_profile_state_path, "w")
    if f then f:write(name .. "\n"); f:close() end
end

local function write_state(on)
    local f = io.open(gamemode_state_path, "w")
    if f then f:write(on and "1\n" or "0\n"); f:close() end
end

local function read_state()
    local f = io.open(gamemode_state_path, "r")
    if not f then return nil end
    local v = f:read("*l")
    f:close()
    return v == "1"
end

local prev_state = read_state()
if prev_state == nil then
    write_state(false)
else
    active = prev_state
    manual_on = prev_state
end
write_profile_state(active_profile)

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
    local changed = eff ~= active
    active = eff
    local profile = profiles[active_profile] or profiles.stable
    local allow_tearing = base.allow_tearing
    local vrr = base.vrr
    local auto_hdr = base.cm_auto_hdr
    if eff then
        allow_tearing = profile.tearing
        vrr = profile.vrr
        auto_hdr = profile.auto_hdr
    end
    hl.config({
        animations = { enabled = not eff },
        general = {
            gaps_in = eff and 0 or base.gaps_in,
            gaps_out = eff and 0 or base.gaps_out,
            allow_tearing = allow_tearing,
        },
        decoration = {
            rounding = eff and 0 or base.rounding,
            inactive_opacity = eff and 1.0 or base.inactive_opacity,
            blur = { enabled = (not eff) and base.blur_enabled or false },
            shadow = { enabled = (not eff) and base.shadow_enabled or false },
        },
        misc = { vrr = vrr },
        render = { cm_auto_hdr = auto_hdr },
    })
    write_state(eff)
    if changed then
        hl.notification.create({ text = eff and "Game Mode ON" or "Game Mode OFF", timeout = 2000 })
    end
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
            if fs then
                active_profile = profile_for_window(w)
                write_profile_state(active_profile)
            end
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
    setProfile = function(name)
        if not profiles[name] then return false end
        active_profile = name
        local f = io.open(profile_default_path, "w")
        if not f then
            hl.exec_cmd("mkdir -p '" .. state_dir:gsub("'", "'\\''") .. "' && printf '%s\\n' '" .. name .. "' > '" .. profile_default_path:gsub("'", "'\\''") .. "'")
        else
            f:write(name .. "\n")
            f:close()
        end
        if active then
            local p = profiles[name]
            local tearing = p.tearing
            hl.config({
                general = { allow_tearing = tearing },
                misc = { vrr = p.vrr },
                render = { cm_auto_hdr = p.auto_hdr },
            })
        end
        write_profile_state(name)
        return true
    end,
}
return IZ_GAMEMODE

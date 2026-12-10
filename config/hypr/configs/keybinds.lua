-- Hyprland Keybindings (defaults sourced from WT_DEFAULTS at top of hyprland.lua)

local d           = rawget(_G, "WT_DEFAULTS") or {}
local mainMod     = d.mod or "SUPER"
local terminal    = d.terminal or "ghostty"
local fileManager = d.file_manager or "luciole"
local browser     = d.browser or "helium-browser"
local launcher    = d.launcher or "qs ipc call launcher toggle"

-- Applications & Session Lock
hl.bind(mainMod .. " + space",  hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd("qs ipc call wallpaper toggle"))
hl.bind(mainMod .. " + V",      hl.dsp.exec_cmd("qs ipc call clipboard toggle"))
hl.bind(mainMod .. " + K",      hl.dsp.exec_cmd("qs ipc call keybinds toggle"))
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd("qs ipc call lock lock"))

-- Window Switcher (ALT + Tab) & Hyprspace Overview (SUPER + Tab)
hl.bind("ALT + Tab",            hl.dsp.exec_cmd("qs ipc call switcher next"))
hl.bind("ALT + SHIFT + Tab",    hl.dsp.exec_cmd("qs ipc call switcher prev"))
if hl.plugin.overview ~= nil then
    hl.bind(mainMod .. " + Tab",         function() hl.plugin.overview.toggle() end)
    hl.bind(mainMod .. " + SHIFT + Tab", function() hl.plugin.overview.toggle("all") end)
end

-- Window Management
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd("~/.config/hypr/scripts/smart-close.sh"))
hl.bind(mainMod .. " + C", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", function()
    local w = hl.get_active_window()
    local cls = w and w.class and w.class:lower() or ""
    if cls:find("zen", 1, true) or cls:find("helium", 1, true) or cls:find("firefox", 1, true) or cls:find("chromium", 1, true) then
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 2, client = 0, action = "toggle" }))
    else
        hl.dispatch(hl.dsp.window.fullscreen(0))
    end
end)
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen(0))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Focus Movement (Arrow Keys + SUPER+ALT+WASD for 60% keyboards)
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + ALT + A", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + ALT + D", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + ALT + W", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + ALT + S", hl.dsp.focus({ direction = "down" }))

-- Swap Windows (SUPER + SHIFT + Arrow Keys)
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "down" }))

-- Workspaces (1-10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (Special Workspace)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Show Desktop Toggle
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("~/.config/hypr/scripts/show-desktop.sh"))

-- Smart Game Mode, Phone Mirror (AMOLED Screen-Off), & Virtual Monitor
hl.bind(mainMod .. " + G",         hl.dsp.exec_cmd("~/.local/bin/game-mode toggle"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("qs ipc call cast openSecondScreen"))
hl.bind("ALT + R", function()
    local w = hl.get_active_window()
    if w ~= nil and w.class == "scrcpy" then
        hl.exec_cmd("~/.local/bin/phone-rotate")
    elseif w ~= nil then
        hl.dispatch(hl.dsp.pass({ window = "address:" .. w.address }))
    end
end)

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Mouse Move / Resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots (HyprCapture with fallback to screenshot.sh)
if hl.plugin.hyprcapture ~= nil then
    hl.bind("Print",         hl.plugin.hyprcapture.open_editor)
    hl.bind("SHIFT + Print", function() hl.plugin.hyprcapture.open("fullscreen") end)
    hl.bind("ALT + Print",   hl.plugin.hyprcapture.record_toggle)
else
    hl.bind("Print",         hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh region"))
    hl.bind("SHIFT + Print", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh full"))
end

-- Audio & Brightness (with Quickshell OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ && qs ipc call osd showVolume"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && qs ipc call osd showVolume"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && qs ipc call osd showVolume"),       { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),                                   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -q set +5% && qs ipc call osd showBrightness"),                     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'm=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-' && qs ipc call osd showBrightness"), { locked = true, repeating = true })

-- Media Controls
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl -i kdeconnect next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl -i kdeconnect play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl -i kdeconnect play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl -i kdeconnect previous"),   { locked = true })

-- Hyprland Window & Layer Rules

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Floating utility windows
local function float_rule(name, match, size)
    hl.window_rule({ name = name, match = match, float = true, center = true, size = size })
end

float_rule("float-pavucontrol",  { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" }, "800 500")
float_rule("float-nm-editor",    { class = "^(nm-connection-editor)$" })
float_rule("float-polkit-agent", { class = "^(hyprpolkitagent|org\\.kde\\.polkit-kde-authentication-agent-1)$" })
float_rule("float-file-dialogs", { title = "^(Open File|Save File|Select Folder|Dosya Aç|Farklı Kaydet)$" })
float_rule("float-swayimg",      { class = "^(swayimg|swayimg_.*)$" }, "1200 760")

-- Games: tearing + bypass blur/shadow/anim/wobble/glow for low latency
local function game_rule(name, match)
    hl.window_rule({
        name      = name,
        match     = match,
        immediate = true,
        opacity   = 1.0,
        no_anim   = true,
        no_blur   = true,
        no_shadow = true,
        no_wobble = true,
        no_glow   = true,
    })
end

game_rule("games-content-low-latency", { content = "game" })
game_rule("games-class-low-latency",   { class = "^(steam_app_.*|cs2|dota2|gamescope|Minecraft.*|factorio)$" })

-- Android Emulator (XWayland) & Desktop Head Unit
hl.window_rule({
    name      = "android-emulator",
    match     = { class = "^Emulator$" },
    float     = true,
    opacity   = 1.0,
    no_blur   = true,
    no_shadow = true,
})

hl.window_rule({
    name  = "desktop-head-unit",
    match = { class = "^desktop-head-unit$" },
    float = true,
})

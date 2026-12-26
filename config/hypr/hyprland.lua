-- Izanagi: Hyprland 0.57+ Native Lua Configuration
-- Modularized under ~/.config/hypr/configs/

-----------------------------
---- DEFAULT APPLICATIONS ---
-----------------------------

WT_DEFAULTS = {
    mod          = "SUPER",
    terminal     = "ghostty",
    file_manager = "luciole",
    browser      = "helium-browser",
    launcher     = "qs ipc call launcher toggle",
}

-----------------
---- MODULES ----
-----------------

require("configs.monitors")
require("configs.env")
require("configs.autostart")
require("configs.appearance")
require("configs.gamemode")
require("configs.input")
require("configs.animations")
require("configs.keybinds")
require("configs.rules")
require("configs.plugins")
pcall(require, "configs.theme")
pcall(require, "configs.user")

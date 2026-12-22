-- Each require() has its own scope, so one failing file doesn't stop the rest.
-- Absolute paths: with `-c` Hyprland resolves relative requires next to the Nix store copy.
local dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/"

require(dir .. "configs/appearance")
require(dir .. "configs/displays")
require(dir .. "configs/env")
require(dir .. "configs/exec")
require(dir .. "configs/input")
require(dir .. "configs/keybinds")
require(dir .. "configs/rules")

-- written by nwg-displays (not home-manager); may not exist yet
pcall(require, dir .. "monitors")
pcall(require, dir .. "workspaces")

-- hosts/<host>/hyprland.lua; loaded last so its monitor rules win over nwg-displays'
require(dir .. "host")

-- then the display menu's layout (configs/displays.lua)
if DISPLAYS then
    DISPLAYS.apply()
end

-- Hyprland entry point (Hyprland 0.57+ reads only Lua config).
-- Wiki: https://wiki.hypr.land/configuring/
--
-- Each require() runs in its own scope, so an error in one file doesn't stop
-- the others from loading.
--
-- Paths are absolute on purpose. home-manager links this file into the Nix
-- store, and when Hyprland is given it with `-c` it resolves relative
-- requires next to the store copy, where configs/ doesn't exist.
local dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/"

require(dir .. "configs/appearance")
require(dir .. "configs/env")
require(dir .. "configs/exec")
require(dir .. "configs/input")
require(dir .. "configs/keybinds")
require(dir .. "configs/rules")

-- monitors.lua and workspaces.lua are written by nwg-displays (writable, not
-- managed by home-manager). pcall: either file may not exist yet.
pcall(require, dir .. "monitors")
pcall(require, dir .. "workspaces")

-- Per-machine settings: hosts/<host>/hyprland.lua (empty if the host has
-- none). Loaded last, so a host's monitor rules win over nwg-displays'.
require(dir .. "host")

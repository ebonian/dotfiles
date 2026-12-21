-- Reference copy only. nwg-displays owns the live ~/.config/hypr/monitors.lua
-- (required by hyprland.lua). eDP-1's mode/scale are overridden by
-- hosts/poon-nixos/hyprland.lua (60/120 Hz by power source).

hl.monitor({ output = "eDP-1", mode = "2880x1800@120.0", position = "316x0", scale = 1.5 })
hl.monitor({ output = "DP-2", mode = "3840x2160@30.0", position = "2236x0", scale = 1.0 })

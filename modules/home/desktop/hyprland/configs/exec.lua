-----------------
--- AUTOSTART ---
-----------------

-- https://wiki.hypr.land/configuring/core/autostart/
-- hl.exec_cmd() runs through `sh -c` and is already asynchronous (no `&`).

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

hl.on("hyprland.start", function()
    -- eww: screen corners, the top islands (power, workspaces, stats) and the
    -- hot-corner triggers that peek them; SUPER+B toggles the islands.
    hl.exec_cmd("eww daemon")
    hl.exec_cmd("sleep 1 && eww open-many corners corners_alt peek_left peek_right islands_left islands_workspaces islands_stats")

    hl.exec_cmd("dunst")

    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(scriptsDir .. "/wallpaper-restore.sh")
end)

-- With the islands hidden (SUPER+B), a workspace switch briefly slides in just
-- the workspaces island.
hl.on("workspace.active", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.config/eww/scripts/ws-flash.sh")
end)

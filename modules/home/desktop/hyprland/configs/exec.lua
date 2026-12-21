-----------------
--- AUTOSTART ---
-----------------

-- https://wiki.hypr.land/configuring/core/autostart/
-- hl.exec_cmd() runs through `sh -c` and is already asynchronous (no `&`).

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")

    hl.exec_cmd("eww daemon")
    hl.exec_cmd("sleep 1 && eww open corners")
    hl.exec_cmd("sleep 1 && eww open corners_alt")

    hl.exec_cmd("dunst")

    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(scriptsDir .. "/wallpaper-restore.sh")
end)

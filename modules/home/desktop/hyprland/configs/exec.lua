-----------------
--- AUTOSTART ---
-----------------

-- hl.exec_cmd() runs through `sh -c` and is already async (no `&`)

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

hl.on("hyprland.start", function()
    hl.exec_cmd("eww daemon")
    hl.exec_cmd("sleep 1 && eww open-many corner_tl corner_tr corner_bl corner_br && " .. scriptsDir .. "/bar.sh show")

    hl.exec_cmd("dunst")

    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(scriptsDir .. "/wallpaper-restore.sh")
end)

hl.on("workspace.active", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.config/eww/scripts/ws-flash.sh")
end)

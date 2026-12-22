-------------------
--- MY PROGRAMS ---
-------------------

local terminal = "ghostty"
local fileManager = "thunar"
local displayManager = "nwg-displays"

------------------
--- MY SCRIPTS ---
------------------

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

local bar = scriptsDir .. "/bar.sh"
-- volume / brightness keys: accelerate while held, show the eww indicator
local level = scriptsDir .. "/level.sh"
local kbdBacklight = scriptsDir .. "/kbd-backlight.sh"
local wallpaper = scriptsDir .. "/wallpaper.sh"
local obsidian = scriptsDir .. "/obsidian.sh"
-- eww level indicator
local osd = os.getenv("HOME") .. "/.config/eww/scripts/osd.sh"
local menu = os.getenv("HOME") .. "/.config/eww/scripts/menu.sh"

-------------------
--- KEYBINDINGS ---
-------------------

local mainMod = "SUPER"

-- "SUPER", "SHIFT", "H" -> "SUPER + SHIFT + H"
local function keys(...)
    return table.concat({ ... }, " + ")
end

hl.bind(keys(mainMod, "Return"), hl.dsp.exec_cmd(terminal))
hl.bind(keys(mainMod, "Q"), hl.dsp.window.close())
hl.bind(keys(mainMod, "F"), hl.dsp.exec_cmd(fileManager))
hl.bind(keys(mainMod, "V"), hl.dsp.window.float({ action = "toggle" }))
hl.bind(keys(mainMod, "D"), hl.dsp.exec_cmd("tofi-drun --drun-launch=true"))
hl.bind(keys(mainMod, "S"), hl.dsp.layout("togglesplit")) -- dwindle
hl.bind(keys(mainMod, "SHIFT", "F"), hl.dsp.window.fullscreen())

local directions = {
    { key = "H", arrow = "left", dx = -50, dy = 0 },
    { key = "L", arrow = "right", dx = 50, dy = 0 },
    { key = "K", arrow = "up", dx = 0, dy = -50 },
    { key = "J", arrow = "down", dx = 0, dy = 50 },
}
for _, d in ipairs(directions) do
    for _, k in ipairs({ d.key, d.arrow }) do
        hl.bind(keys(mainMod, "CTRL", k), hl.dsp.window.resize({ x = d.dx, y = d.dy, relative = true }), { repeating = true })
        hl.bind(keys(mainMod, "SHIFT", k), hl.dsp.window.move({ direction = d.arrow, group_aware = true }))
        hl.bind(keys(mainMod, k), hl.dsp.focus({ direction = d.arrow }))
    end
end

for i = 1, 10 do
    local k = tostring(i % 10) -- workspace 10 is on key 0
    hl.bind(keys(mainMod, k), hl.dsp.focus({ workspace = i }))
    hl.bind(keys(mainMod, "SHIFT", k), hl.dsp.window.move({ workspace = i }))
end

hl.bind(keys(mainMod, "t"), hl.dsp.group.toggle())
hl.bind(keys(mainMod, "ALT", "l"), hl.dsp.group.next())
hl.bind(keys(mainMod, "ALT", "h"), hl.dsp.group.prev())

-- scratchpad
hl.bind(keys(mainMod, "X"), hl.dsp.workspace.toggle_special("magic"))
hl.bind(keys(mainMod, "SHIFT", "X"), hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind(keys(mainMod, "SHIFT", "M"), hl.dsp.workspace.move({ monitor = "+1" }))

hl.bind(keys(mainMod, "mouse_down"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(keys(mainMod, "mouse_up"), hl.dsp.focus({ workspace = "e-1" }))

hl.bind(keys(mainMod, "mouse:272"), hl.dsp.window.drag(), { mouse = true })
hl.bind(keys(mainMod, "mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- no middle-click paste: clear the primary selection; non_consuming keeps the click itself working
hl.bind("mouse:274", hl.dsp.exec_cmd("wl-copy -pc"), { non_consuming = true })

hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(level .. " brightness down"), { repeating = true, locked = true }) -- FN+F7
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(level .. " brightness up"), { repeating = true, locked = true }) -- FN+F8
-- releasing the key ends a hold (level.sh tells a hold from taps by this)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(level .. " release brightness"), { release = true, locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(level .. " release brightness"), { release = true, locked = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd(kbdBacklight .. " --dec")) -- FN+F2
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd(kbdBacklight .. " --inc")) -- FN+F3

-- screenshots: see screenshot.nix
local grimblast = "XDG_SCREENSHOTS_DIR=$HOME/Pictures/Screenshots grimblast"
hl.bind("Print", hl.dsp.exec_cmd(grimblast .. " --notify --freeze copy area"))
-- satty: Enter copies, Ctrl+S saves
hl.bind(keys(mainMod, "SHIFT", "S"), hl.dsp.exec_cmd(grimblast .. " --freeze save area - | satty --filename -"))
hl.bind(keys(mainMod, "Print"), hl.dsp.exec_cmd(grimblast .. " --notify copy active"))
hl.bind(keys("SHIFT", "Print"), hl.dsp.exec_cmd(grimblast .. " --notify copysave output"))

hl.bind(keys(mainMod, "B"), hl.dsp.exec_cmd(bar))

-- eww can't read keys: while a menu is open menu.sh holds the "menu" submap, which swallows the rest
hl.bind(keys(mainMod, "P"), hl.dsp.exec_cmd(menu .. " open power"))
hl.bind(keys(mainMod, "SHIFT", "P"), hl.dsp.exec_cmd(menu .. " open display"))
hl.define_submap("menu", function()
    for _, d in ipairs(directions) do
        for _, k in ipairs({ d.key, d.arrow }) do
            hl.bind(k, hl.dsp.exec_cmd(menu .. " key " .. d.arrow), { repeating = true })
        end
    end
    for _, k in ipairs({ "Return", "KP_Enter", "space" }) do
        hl.bind(k, hl.dsp.exec_cmd(menu .. " key enter"))
    end
    for _, k in ipairs({ "Escape", "Q" }) do
        hl.bind(k, hl.dsp.exec_cmd(menu .. " key escape"))
    end
    hl.bind(keys(mainMod, "P"), hl.dsp.exec_cmd(menu .. " open power"))
    hl.bind(keys(mainMod, "SHIFT", "P"), hl.dsp.exec_cmd(menu .. " open display"))
    -- let clicks through past the catch-all
    for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274", "mouse_up", "mouse_down" }) do
        hl.bind(button, hl.dsp.no_op(), { non_consuming = true })
    end
    hl.bind("catchall", hl.dsp.no_op())
end)

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(level .. " volume up"), { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(level .. " volume down"), { repeating = true, locked = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(level .. " release volume"), { release = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(level .. " release volume"), { release = true, locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && " .. osd .. " volume"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle && " .. osd .. " mic"), { locked = true })

hl.bind(keys(mainMod, "SHIFT", "w"), hl.dsp.exec_cmd(wallpaper))

hl.bind(keys(mainMod, "SHIFT", "D"), hl.dsp.exec_cmd(displayManager))

hl.bind(keys(mainMod, "SHIFT", "O"), hl.dsp.exec_cmd(obsidian))

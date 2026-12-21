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
-- on-screen level indicator in the workspaces island (eww)
local osd = os.getenv("HOME") .. "/.config/eww/scripts/osd.sh"

-------------------
--- KEYBINDINGS ---
-------------------

-- https://wiki.hypr.land/configuring/core/binds/
-- Dispatchers: https://wiki.hypr.land/configuring/core/dispatchers/
local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- "SUPER", "SHIFT", "H" -> "SUPER + SHIFT + H"
local function keys(...)
    return table.concat({ ... }, " + ")
end

hl.bind(keys(mainMod, "Return"), hl.dsp.exec_cmd(terminal))
hl.bind(keys(mainMod, "Q"), hl.dsp.window.close())
hl.bind(keys(mainMod, "F"), hl.dsp.exec_cmd(fileManager))
hl.bind(keys(mainMod, "V"), hl.dsp.window.float({ action = "toggle" }))
hl.bind(keys(mainMod, "D"), hl.dsp.exec_cmd("tofi-drun --drun-launch=true"))
hl.bind(keys(mainMod, "P"), hl.dsp.window.pseudo()) -- dwindle
hl.bind(keys(mainMod, "S"), hl.dsp.layout("togglesplit")) -- dwindle
hl.bind(keys(mainMod, "SHIFT", "F"), hl.dsp.window.fullscreen())

-- Resize (repeats while held), move window (in/out of groups), move focus.
-- Each direction is bound on both its vim key and its arrow key.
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

-- Switch workspaces with mainMod + [0-9];
-- move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local k = tostring(i % 10) -- workspace 10 is on key 0
    hl.bind(keys(mainMod, k), hl.dsp.focus({ workspace = i }))
    hl.bind(keys(mainMod, "SHIFT", k), hl.dsp.window.move({ workspace = i }))
end

-- Grouped windows
hl.bind(keys(mainMod, "t"), hl.dsp.group.toggle())
hl.bind(keys(mainMod, "ALT", "l"), hl.dsp.group.next())
hl.bind(keys(mainMod, "ALT", "h"), hl.dsp.group.prev())

-- Special workspace (scratchpad)
hl.bind(keys(mainMod, "X"), hl.dsp.workspace.toggle_special("magic"))
hl.bind(keys(mainMod, "SHIFT", "X"), hl.dsp.window.move({ workspace = "special:magic" }))

-- Move current workspace to next monitor
hl.bind(keys(mainMod, "SHIFT", "M"), hl.dsp.workspace.move({ monitor = "+1" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(keys(mainMod, "mouse_down"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(keys(mainMod, "mouse_up"), hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(keys(mainMod, "mouse:272"), hl.dsp.window.drag(), { mouse = true })
hl.bind(keys(mainMod, "mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Disable middle-click paste (clear primary selection on middle click).
-- non_consuming passes the click through, so "open link in new tab" still works.
hl.bind("mouse:274", hl.dsp.exec_cmd("wl-copy -pc"), { non_consuming = true })

-- Special Keys / Hot Keys
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(level .. " brightness down"), { repeating = true, locked = true }) -- FN+F7
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(level .. " brightness up"), { repeating = true, locked = true }) -- FN+F8
-- releasing the key ends a hold (level.sh tells a hold from taps by this)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(level .. " release brightness"), { release = true, locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(level .. " release brightness"), { release = true, locked = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd(kbdBacklight .. " --dec")) -- FN+F2
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd(kbdBacklight .. " --inc")) -- FN+F3

-- Screenshots (grimblast + satty, see modules/home/desktop/screenshot.nix)
local grimblast = "XDG_SCREENSHOTS_DIR=$HOME/Pictures/Screenshots grimblast"
-- Freeze, select an area, copy it
hl.bind("Print", hl.dsp.exec_cmd(grimblast .. " --notify --freeze copy area"))
-- Freeze, select an area, annotate in satty (Enter = copy, Ctrl+S = save)
hl.bind(keys(mainMod, "SHIFT", "S"), hl.dsp.exec_cmd(grimblast .. " --freeze save area - | satty --filename -"))
-- Copy the focused window
hl.bind(keys(mainMod, "Print"), hl.dsp.exec_cmd(grimblast .. " --notify copy active"))
-- Save the current monitor to ~/Pictures/Screenshots and copy it
hl.bind(keys("SHIFT", "Print"), hl.dsp.exec_cmd(grimblast .. " --notify copysave output"))

-- Show/hide the top islands (eww)
hl.bind(keys(mainMod, "B"), hl.dsp.exec_cmd(bar))

-- Audio
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(level .. " volume up"), { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(level .. " volume down"), { repeating = true, locked = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(level .. " release volume"), { release = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(level .. " release volume"), { release = true, locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && " .. osd .. " volume"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle && " .. osd .. " mic"), { locked = true })

-- Select wallpaper with tofi
hl.bind(keys(mainMod, "SHIFT", "w"), hl.dsp.exec_cmd(wallpaper))

-- Open display manager
hl.bind(keys(mainMod, "SHIFT", "D"), hl.dsp.exec_cmd(displayManager))

-- Focus or launch Obsidian
hl.bind(keys(mainMod, "SHIFT", "O"), hl.dsp.exec_cmd(obsidian))

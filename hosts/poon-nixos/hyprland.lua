-- G14-only Hyprland settings. Linked to ~/.config/hypr/host.lua by
-- hosts/poon-nixos/home.nix and required last by the shared hyprland.lua,
-- so the panel rule below wins over nwg-displays' monitors.lua.

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

-- ASUS Slash LED bar off at login
hl.on("hyprland.start", function()
    hl.exec_cmd("sudo asusctl slash light off")
end)

-- Internal panel: 1.5x, 120 Hz on AC and 60 Hz on battery to save power.
--
-- BAT1's status is the only reliable AC signal on this machine: the ACPI AC
-- adapter misses USB-C PD charging (the same reason tlp-power-source-sync
-- exists in default.nix). Hyprland has no power event, so a timer polls the
-- sysfs file every 5 s. The panel only changes mode when the state flips.
local function onBattery()
    local f = io.open("/sys/class/power_supply/BAT1/status", "r")
    if not f then
        return false
    end
    local status = f:read("*l")
    f:close()
    return status == "Discharging"
end

local panelOnBattery = onBattery()

local function applyPanel()
    hl.monitor({
        output = "eDP-1",
        mode = panelOnBattery and "2880x1800@60" or "2880x1800@120",
        position = "auto",
        scale = 1.5,
    })
end

applyPanel()

-- Started from events, not at load time: `Hyprland --verify-config` has no
-- event loop and segfaults on any hl.timer (0.57.2). It does fire
-- config.reloaded, but with no monitors, so that's the guard. The Lua state
-- is rebuilt on every reload, so the timer is started again after each one.
local panelTimer = nil
local function startPanelTimer()
    if panelTimer then
        return
    end
    panelTimer = hl.timer(function()
        local now = onBattery()
        if now ~= panelOnBattery then
            panelOnBattery = now
            applyPanel()
        end
    end, { timeout = 5000, type = "repeat" })
end
hl.on("hyprland.start", startPanelTimer) -- never fires under --verify-config
hl.on("config.reloaded", function()
    if #hl.get_monitors() > 0 then
        startPanelTimer()
    end
end)

-- Variable refresh only for fullscreen video/games (3). The panel's adaptive
-- sync support is unconfirmed; set to 0 if fullscreen video flickers.
hl.config({
    misc = {
        vrr = 3,
    },
})

-- Seamless horizontal workspace slide on this panel. Waybar reserves a 30 px
-- strip on the left of every workspace, and a plain slide moves workspaces a
-- full screen width (1920 logical px at scale 1.5), so the incoming
-- workspace's empty strip crosses the screen and shows the wallpaper. Move
-- them ~1890 px instead: (1920 + gaps_workspaces 7) * 98% = 1888.5, i.e. the
-- workspaces overlap by 1.5 px. Less than ~1 px can open a 1 px seam when
-- positions get rounded at 1.5x; up to 2 px is hidden in the window borders.
-- Both numbers must be whole; recompute if the bar width or the scale
-- changes. (gaps_workspaces only affects this animation and workspace
-- swipes, not window layout.)
hl.config({
    general = {
        gaps_workspaces = 7,
    },
})
hl.animation({ leaf = "workspaces", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slide 98%" })

-- Toggle battery charge limit (80% / 100%) via asusctl
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd(scriptsDir .. "/battery-limit.sh"))

-- Toggle dGPU: Integrated (battery) <-> Hybrid (logout required to apply), via supergfxctl
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd(scriptsDir .. "/gpu-mode.sh"))

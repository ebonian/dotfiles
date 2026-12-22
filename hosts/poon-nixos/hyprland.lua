-- G14-only settings; required last by the shared hyprland.lua so they win over monitors.lua.

local scriptsDir = os.getenv("HOME") .. "/.config/hypr/scripts"

hl.on("hyprland.start", function()
    hl.exec_cmd("sudo asusctl slash light off")
end)

-- Panel: 120 Hz on AC, 60 Hz on battery. BAT1 is the only reliable AC signal (the ACPI adapter
-- misses USB-C PD) and Hyprland has no power event, so a timer polls it.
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

-- Passed to configs/displays.lua, which places the panel; this only sets mode and scale.
local function panelRule()
    return {
        output = "eDP-1",
        mode = panelOnBattery and "2880x1800@60" or "2880x1800@120",
        scale = 1.5,
    }
end

DISPLAYS.panel = panelRule()

-- Started from events, not at load: `Hyprland --verify-config` segfaults on hl.timer (0.57.2)
-- and fires config.reloaded with no monitors. Lua state resets on reload, so restart it each time.
local panelTimer = nil
local function startPanelTimer()
    if panelTimer then
        return
    end
    panelTimer = hl.timer(function()
        local now = onBattery()
        if now ~= panelOnBattery then
            panelOnBattery = now
            DISPLAYS.panel = panelRule()
            DISPLAYS.apply()
        end
    end, { timeout = 5000, type = "repeat" })
end
hl.on("hyprland.start", startPanelTimer) -- never fires under --verify-config
hl.on("config.reloaded", function()
    if #hl.get_monitors() > 0 then
        startPanelTimer()
    end
end)

-- VRR for fullscreen only; set to 0 if fullscreen video flickers.
hl.config({
    misc = {
        vrr = 3,
    },
    -- No auto HDR on fullscreen: Brave tags its content as HDR, which maxes the backlight.
    render = {
        cm_auto_hdr = 0,
    },
})

-- Overlap workspaces so 1.5x rounding never shows a 1 px wallpaper seam:
-- (1920 + gaps_workspaces 18) * 99% = 1918.62. Recompute if the scale changes.
hl.config({
    general = {
        gaps_workspaces = 18,
    },
})
hl.animation({ leaf = "workspaces", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slide 99%" })

-- Toggle battery charge limit (80% / 100%)
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd(scriptsDir .. "/battery-limit.sh"))

-- Toggle dGPU: Integrated <-> Hybrid (applies on logout)
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd(scriptsDir .. "/gpu-mode.sh"))

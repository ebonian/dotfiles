----------------
--- DISPLAYS ---
----------------

-- Layout from the eww display menu (saved by eww scripts/displays.sh). Hosts set
-- their panel in DISPLAYS.panel, not hl.monitor, so they can't undo the layout.
-- Monitor rules merge per field, so every rule sets both `disabled` and `mirror`.

local stateFile = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr/displays.lua"

DISPLAYS = { panel = nil }

local function isInternal(name)
    return name:match("^eDP") ~= nil or name:match("^LVDS") ~= nil or name:match("^DSI") ~= nil
end

-- includes disabled outputs
local function plugged()
    local names = {}
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        names[#names + 1] = m.name
    end
    table.sort(names)
    return names
end

local function merged(...)
    local out = {}
    for _, t in ipairs({ ... }) do
        for k, v in pairs(t) do
            out[k] = v
        end
    end
    return out
end

-- `usable` is false when the layout names an output that isn't plugged in
local function saved(names)
    local ok, layout = pcall(dofile, stateFile)
    if not ok or type(layout) ~= "table" or type(layout.rules) ~= "table" then
        return nil, false
    end
    local present = {}
    for _, n in ipairs(names) do
        present[n] = true
    end
    for _, rule in ipairs(layout.rules) do
        if not present[rule.output] then
            return layout.rules, false
        end
    end
    return layout.rules, true
end

local lastPlugged = nil

function DISPLAYS.apply()
    local names = plugged()
    lastPlugged = table.concat(names, " ")
    local rules, usable = saved(names)
    local panel = DISPLAYS.panel

    if not usable then
        -- built-in panel alone (the layout may have disabled or mirrored it)
        if panel then
            hl.monitor(merged(panel, { position = "auto", disabled = false, mirror = "" }))
        elseif rules then
            for _, name in ipairs(names) do
                if isInternal(name) then
                    hl.monitor({ output = name, mode = "preferred", position = "auto", scale = "auto", disabled = false, mirror = "" })
                end
            end
        end
        return
    end

    for _, rule in ipairs(rules) do
        if panel and rule.output == panel.output and not rule.disabled then
            -- the host decides mode and scale, the layout the position
            rule = merged(rule, { mode = panel.mode, scale = panel.scale })
        end
        hl.monitor(rule)
    end
end

-- delayed until a removed output is gone from the list; enable/disable alone is skipped
local function onPlug()
    hl.timer(function()
        if table.concat(plugged(), " ") ~= lastPlugged then
            DISPLAYS.apply()
        end
    end, { timeout = 500, type = "oneshot" })
end
hl.on("monitor.added", onPlug)
hl.on("monitor.removed", onPlug)

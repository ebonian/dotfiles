--------------------
--- WINDOW RULES ---
--------------------

-- https://wiki.hypr.land/configuring/core/rules/window-rules/

-- Ignore maximize requests from all apps.
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Keep Brave rendering while hidden (capped by misc:render_unfocused_fps,
-- default 15). Costs a little battery; drop the rule if it's not needed.
hl.window_rule({
    name = "brave-render-unfocused",
    match = { class = "^(brave-browser)$" },
    render_unfocused = true,
})

hl.window_rule({
    name = "obsidian-focus-on-activate",
    match = { class = "^(obsidian)$" },
    focus_on_activate = true,
})

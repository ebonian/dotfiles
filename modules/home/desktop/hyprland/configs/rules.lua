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

-------------------
--- LAYER RULES ---
-------------------

-- The eww top islands slide in from above the screen when shown (SUPER+B)
-- and back out the same way when hidden.
hl.layer_rule({
    name = "islands-slide",
    match = { namespace = "^islands$" },
    animation = "slide top",
})

-- The islands' sound / Wi-Fi panels pop open like a popover; the invisible
-- full-screen layer behind them (closes a panel on an outside click) has
-- nothing to animate.
hl.layer_rule({
    name = "panel-popin",
    match = { namespace = "^panel$" },
    animation = "popin 90%",
})
hl.layer_rule({
    name = "panel-closer-instant",
    match = { namespace = "^panel-closer$" },
    no_anim = true,
})
-- Same for the invisible hot-corner triggers (eww peek_left / peek_right).
hl.layer_rule({
    name = "peek-instant",
    match = { namespace = "^peek$" },
    no_anim = true,
})

-- The session confirm dialog pops in over a backdrop that fades in.
hl.layer_rule({
    name = "dialog-popin",
    match = { namespace = "^dialog$" },
    animation = "popin 90%",
})
hl.layer_rule({
    name = "dialog-backdrop-fade",
    match = { namespace = "^dialog-backdrop$" },
    animation = "fade",
})

--------------------
--- WINDOW RULES ---
--------------------

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- keep Brave rendering while hidden (capped by misc:render_unfocused_fps); costs some battery
hl.window_rule({
    name = "brave-render-unfocused",
    match = { class = "^(brave-browser)$" },
    render_unfocused = true,
})

hl.window_rule({
    name = "float-rounded",
    match = { float = true },
    rounding = 12,
    border_size = 1,
})

-- bar-slide-pin.patch reads this tag: terminals stay still while the bar slides
hl.window_rule({
    name = "terminal-barpin",
    match = { class = "^(com\\.mitchellh\\.ghostty|kitty|foot|Alacritty|org\\.wezfurlong\\.wezterm)$" },
    tag = "+barpin",
})

-- a workspace's only tiled window rises from the bottom instead of popping in place
hl.window_rule({
    name = "tiled-first-rises",
    match = { float = false, workspace = "w[t1]" },
    animation = "slide bottom",
})
hl.window_rule({
    name = "float-popin",
    match = { float = true },
    animation = "popin",
})

-- Thunar's dialogs share its class: only the main window ("<folder> - Thunar") is sized
hl.window_rule({
    name = "thunar-float",
    match = { class = "^(thunar)$" },
    float = true,
    center = true,
})
hl.window_rule({
    name = "thunar-size",
    match = { class = "^(thunar)$", title = ".* - Thunar" },
    size = "monitor_w*0.55 monitor_h*0.6",
})

hl.window_rule({
    name = "obsidian-focus-on-activate",
    match = { class = "^(obsidian)$" },
    focus_on_activate = true,
})

-------------------
--- LAYER RULES ---
-------------------

hl.layer_rule({
    name = "islands-slide",
    match = { namespace = "^islands$" },
    animation = "slide top",
})
hl.layer_rule({
    name = "indicator-slide",
    match = { namespace = "^indicator$" },
    animation = "slide top",
})
hl.layer_rule({
    name = "bar-slide",
    match = { namespace = "^bar$" },
    animation = "slide top",
})
hl.layer_rule({
    name = "bar-under-instant",
    match = { namespace = "^bar-under$" },
    no_anim = true,
})

-- panel-closer: invisible full-screen layer that closes a panel on an outside click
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
-- under a fullscreen window "slide" layers slide out instead of fading (layer-fullscreen-slide.patch)
hl.layer_rule({
    name = "corners-top-slide",
    match = { namespace = "^corners-top$" },
    animation = "slide top",
})
hl.layer_rule({
    name = "corners-bottom-slide",
    match = { namespace = "^corners-bottom$" },
    animation = "slide bottom",
})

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

---------------------
--- LOOK AND FEEL ---
---------------------

-- All options: https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,

        border_size = 2,

        -- https://wiki.hypr.land/configuring/core/config-options/ for color/gradient syntax
        col = {
            active_border = "rgba(212121ff)",
            inactive_border = "rgba(212121ff)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- See https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "scrolling",
    },

    decoration = {
        rounding = 12,

        -- Change transparency of focused and unfocused windows
        active_opacity = 1.0,
        inactive_opacity = 1.0,

        -- Off on purpose: blur and shadows are the main GPU/battery cost
        blur = { enabled = false },
        shadow = { enabled = false },
    },

    animations = {
        enabled = true,
    },

    -- https://wiki.hypr.land/configuring/layouts/dwindle-layout/
    -- (dwindle:pseudotile was removed in 0.55; SUPER+P pseudo still works)
    dwindle = {
        preserve_split = true,
    },

    -- https://wiki.hypr.land/configuring/layouts/master-layout/
    master = {
        new_status = "master",
    },

    -- https://wiki.hypr.land/configuring/layouts/scrolling-layout/
    scrolling = {
        column_width = 0.85,
        fullscreen_on_one_column = true,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgba(000000ff)",
        middle_click_paste = false,
        font_family = "CaskaydiaCove Nerd Font",
    },

    group = {
        col = {
            border_active = "rgba(212121ff)",
            border_inactive = "rgba(212121ff)",
        },

        groupbar = {
            font_size = 10,
            gradients = true,
            height = 18,
            indicator_height = 0,
            scrolling = false,
            gradient_rounding = 8,
            gradient_round_only_edges = false,
            text_color = "rgba(ddddddff)",
            col = {
                active = "rgba(212121ff)",
                inactive = "rgba(000000ff)",
            },
            gaps_in = 4,
            gaps_out = 4,
            keep_upper_gap = false,
        },
    },
})

-- https://wiki.hypr.land/configuring/core/animations/
hl.animation({ leaf = "fadeDpms", enabled = true, speed = 5, bezier = "default" })
hl.animation({ leaf = "monitorAdded", enabled = true, speed = 5, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "default", style = "fade" })

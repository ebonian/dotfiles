---------------------
--- LOOK AND FEEL ---
---------------------

-- All options: https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in = 0,
        gaps_out = 0,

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
        rounding = 0,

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
            gradient_rounding = 0,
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
-- One motion for everything. Every animation (window open/close/move, fades,
-- workspaces, layers, ...) inherits `global`, so nothing else overrides speed
-- or curve: SUPER+H/L scrolling (window moves), workspace switches and the
-- rest all feel the same. Change it here. speed is in 100 ms units.
-- Global (not local) so host.lua can reuse it for its workspace slide tweak.
MOTION = { speed = 8, bezier = "default" }

hl.animation({ leaf = "global", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier })
hl.animation({ leaf = "workspaces", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slide" })
-- Scratchpad (special workspace): rises in from the bottom and drops back
-- out through the bottom. Same motion as everything else. ("slidevert X" =
-- arrive from / leave toward X's opposite side, hence "top" on the way out.)
-- Hyprland always fades the scratchpad as well; that is hard-coded.
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert bottom" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert top" })

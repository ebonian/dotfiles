---------------------
--- LOOK AND FEEL ---
---------------------

-- All options: https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in = 0,
        gaps_out = 0,

        -- floating windows get theirs from a rule (rules.lua)
        border_size = 0,

        -- the eww islands' gray
        col = {
            active_border = "rgb(262626)",
            inactive_border = "rgb(262626)",
        },

        resize_on_border = false,

        allow_tearing = false,

        layout = "scrolling",
    },

    decoration = {
        rounding = 0,

        active_opacity = 1.0,
        inactive_opacity = 1.0,

        -- off: blur and shadows are the main GPU/battery cost
        blur = { enabled = false },
        shadow = { enabled = false },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    scrolling = {
        column_width = 0.85,
        fullscreen_on_one_column = true,
        -- only hard focus scrolls; the soft focus on workspace switch scrolled
        -- columns mid-slide
        follow_min_visible = 1.0,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgba(000000ff)",
        middle_click_paste = false,
        font_family = "CaskaydiaCove Nerd Font",
    },

    group = {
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

-- speed is in 100 ms units. Global so host.lua can reuse it.
MOTION = { speed = 8, bezier = "default" }

hl.animation({ leaf = "global", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier })

-- stays opaque until the end (with fade off a closing window vanishes before its slide ends)
hl.curve("opaqueToEnd", { type = "bezier", points = { { 1, 0 }, { 1, 0 } } })
-- top bar slide (scripts/bar.sh); "default" jumps 40% in its first frame
hl.curve("barGlide", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
BAR_MOTION = { speed = 5, bezier = "barGlide" }
-- same curve, own name: bar-slide-pin.patch recognises the bar by "barGlide"
hl.curve("windowGlide", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
WINDOW_MOTION = { speed = 5, bezier = "windowGlide" }
hl.animation({ leaf = "windowsMove", enabled = true, speed = WINDOW_MOTION.speed, bezier = WINDOW_MOTION.bezier })
hl.animation({ leaf = "workspaces", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slide" })
hl.animation({ leaf = "fadeIn", enabled = false })
-- drawn under the windows making room (window-slide-behind.patch)
hl.animation({ leaf = "windowsIn", enabled = true, speed = WINDOW_MOTION.speed, bezier = WINDOW_MOTION.bezier, style = "popin 100%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = WINDOW_MOTION.speed, bezier = WINDOW_MOTION.bezier, style = "popin 100%" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = WINDOW_MOTION.speed, bezier = "opaqueToEnd" })
-- scratchpad in and out through the bottom ("slidevert top" leaves toward the bottom);
-- special-workspace-no-fade.patch keeps it opaque
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert bottom" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert top" })

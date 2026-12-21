---------------------
--- LOOK AND FEEL ---
---------------------

-- All options: https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in = 0,
        gaps_out = 0,

        -- No window borders, active or inactive (this also covers grouped windows)
        border_size = 0,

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
        -- Only keyboard / click focus scrolls the view (default 0.4: any
        -- "soft" focus of a column at least 40% on screen did too). Switching
        -- to a workspace focuses its last window softly; when that one hung
        -- partly off screen, the columns scrolled during the workspace slide,
        -- and a column still on its way in was skipped until it landed (blank,
        -- then popping in as the slide ended). Now a workspace comes back
        -- exactly as you left it.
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
-- Stock Hyprland always fades the scratchpad too; our patch
-- (modules/nixos/desktop/hyprland-patches/special-workspace-no-fade.patch)
-- keeps it opaque for plain slide styles.
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert bottom" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = MOTION.speed, bezier = MOTION.bezier, style = "slidevert top" })

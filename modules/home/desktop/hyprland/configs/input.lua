-------------
--- INPUT ---
-------------

hl.config({
    input = {
        kb_layout = "us,th",
        kb_variant = "",
        kb_model = "",
        kb_options = "grp:alt_shift_toggle,ctrl:nocaps,rightalt:backspace",
        kb_rules = "",

        follow_mouse = 0,

        sensitivity = -0.15,

        touchpad = {
            natural_scroll = true,
            scroll_factor = 0.25,
            middle_button_emulation = false,
        },
    },
})

----------------
--- GESTURES ---
----------------

hl.gesture({ fingers = 2, direction = "pinchout", action = "cursor_zoom" })

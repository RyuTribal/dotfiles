-- The cyberpunk theme's Hyprland look. axon's loader runs this file last, after every keybind, with
-- only the look functions of hl. Square corners and a 1px border; the active window gets a red
-- border and the only glow (Main board). Motion is short and flat: nothing overshoots.

hl.curve("quintOut", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("cubicIn", { type = "bezier", points = { { 0.55, 0.055 }, { 0.675, 0.19 } } })
hl.curve("cubicOut", { type = "bezier", points = { { 0.215, 0.61 }, { 0.355, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "quintOut", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.7, bezier = "cubicIn", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "quintOut", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "linear" })
hl.animation({ leaf = "fade", enabled = true, speed = 2, bezier = "linear" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.5, bezier = "quintOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.7, bezier = "cubicIn", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1, bezier = "linear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.7, bezier = "linear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "quintOut", style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 2.5, bezier = "quintOut", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 1.7, bezier = "cubicIn", style = "slidevert" })

hl.config({
    general = {
        gaps_in = {{ tokens.sizes.gaps_in }},
        gaps_out = {{ tokens.sizes.gaps_out }},
        gaps_workspaces = {{ tokens.sizes.gaps_workspaces }},
        border_size = {{ tokens.sizes.border }},
        col = {
            active_border = "{{ extra['red'] | hypr }}",
            inactive_border = "{{ extra['line-2'] | hypr }}",
            nogroup_border = "{{ extra['line-2'] | hypr }}",
            nogroup_border_active = "{{ extra['red'] | hypr }}",
        },
        snap = {
            window_gap = {{ tokens.sizes.gaps_in }},
            monitor_gap = {{ tokens.sizes.gaps_out }},
        },
    },
    decoration = {
        rounding = {{ tokens.rounding.window }},
        blur = {
            enabled = true,
            xray = true,
            special = false,
            new_optimizations = true,
            size = 7,
            passes = 2,
            brightness = 1,
            noise = 0.02,
            contrast = 1,
            popups = true,
            popups_ignorealpha = 0.6,
            input_methods = true,
            input_methods_ignorealpha = 0.8,
        },
        shadow = {
{%- if knobs.glow %}
            -- The active window's glow: 0 0 16px red at 0.2. Inactive windows cast nothing.
            enabled = true,
            range = 16,
            offset = "0 0",
            render_power = 2,
            color = "{{ extra['red'] | alpha(0.2) | hypr }}",
            color_inactive = "{{ extra['void'] | alpha(0) | hypr }}",
{%- else %}
            enabled = false,
{%- endif %}
        },
        dim_inactive = false,
    },
    group = {
        col = {
            border_active = "{{ extra['cy'] | hypr }}",
            border_inactive = "{{ extra['line-2'] | hypr }}",
            border_locked_active = "{{ extra['yel'] | hypr }}",
            border_locked_inactive = "{{ extra['yel-mid'] | hypr }}",
        },
        groupbar = {
            font_family = "{{ fonts.main }}",
            font_size = 11,
            height = 16,
            rounding = 0,
            gradients = true,
            gradient_rounding = 0,
            indicator_height = 2,
            text_color = "{{ extra['ink'] | hypr }}",
            col = {
                active = "{{ extra['red-fill'] | hypr }}",
                inactive = "{{ extra['void-1'] | hypr }}",
                locked_active = "{{ extra['yel-fill'] | hypr }}",
                locked_inactive = "{{ extra['void-1'] | hypr }}",
            },
        },
    },
    animations = {
        enabled = true,
    },
    misc = {
        background_color = "{{ colors.background | hypr }}",
    },
})

-- ######## Workspace rules ########
hl.workspace_rule({
    workspace = "special:special",
    gaps_out = 30,
})

-- ######## Layer rules ########
hl.layer_rule({ match = { namespace = ".*" }, xray = true })
hl.layer_rule({ match = { namespace = "^(walker)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(selection)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(overview)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(anyrun)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "indicator.*" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(hyprpicker)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(noanim)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^(gtk-layer-shell)$" }, blur = true })
hl.layer_rule({ match = { namespace = "^(gtk-layer-shell)$" }, ignore_alpha = 0.0 })
hl.layer_rule({ match = { namespace = "^(launcher)$" }, blur = true })
hl.layer_rule({ match = { namespace = "^(launcher)$" }, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "^(logout_dialog)$" }, blur = true })
hl.layer_rule({ match = { namespace = "gtk4-layer-shell" }, no_anim = true })

-- ######## iris layers ########
-- Every iris window is the layer iris:<slot> (lib/shell/ShellWindow.qml). The boards blur what is
-- behind each translucent ground with backdrop-filter, so these layers blur the real windows
-- behind them (xray off, overriding the ".*" rule above) at the one size decoration.blur sets
-- (size 7, passes 2: about the boards' blur(14px)). ignore_alpha sits under the lowest ground a
-- layer draws (rail 0.80, panel 0.90) and over the red glow (0.40), so a layer's transparent
-- margins stay clear. The overview's sits over its scrim (0.72) too, which the Overview board
-- leaves sharp; the session screen blurs under its scrim, as the Session board says.
-- background (the desk clock's plate), screen_corners (opaque void) and screenshot (its own
-- frozen capture) draw nothing the boards blur, so they get no rule.
hl.layer_rule({ match = { namespace = "iris:.*" }, xray = false, blur_popups = true })
hl.layer_rule({ match = { namespace = "iris:bar" }, blur = true, ignore_alpha = 0.5, animation = "slide" })
hl.layer_rule({ match = { namespace = "iris:tooltip" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:top_menu" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:calendar_window" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:sidebar_right" }, blur = true, ignore_alpha = 0.5, animation = "slide right" })
hl.layer_rule({ match = { namespace = "iris:cheatsheet" }, blur = true, ignore_alpha = 0.5, animation = "slide bottom" })
hl.layer_rule({ match = { namespace = "iris:theme_menu" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:wallpaper_selector" }, blur = true, ignore_alpha = 0.5, animation = "slide top" })
hl.layer_rule({ match = { namespace = "iris:notification_popup" }, blur = true, ignore_alpha = 0.5, animation = "fade" })
hl.layer_rule({ match = { namespace = "iris:osd" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:reload_popup" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:config_error_toast" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "iris:overview" }, blur = true, ignore_alpha = 0.79, no_anim = true })
hl.layer_rule({ match = { namespace = "iris:session_screen" }, blur = true, ignore_alpha = 0.0, no_anim = true })
hl.layer_rule({ match = { namespace = "iris:screen_corners" }, no_anim = true })
hl.layer_rule({ match = { namespace = "iris:screenshot" }, no_anim = true })

-- Pinned windows: the "yours" cyan.
hl.window_rule({
    match        = { pin = 1 },
    border_color = "{{ extra['cy'] | hypr }}",
})

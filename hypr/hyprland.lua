-----------------------------------------------------------------------------------------
-- HYPRLAND CONFIGURATION (Lua format for Hyprland 0.55+)
-- Migrated from hyprland.conf
-----------------------------------------------------------------------------------------

------------------
-- MONITORS
------------------
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1200@60.00",
    position = "auto",
    scale    = 1,
})

--------------------
-- MY PROGRAMS
--------------------
local home        = os.getenv("HOME") or ""
local terminal    = "kitty"
local fileManager = "nautilus"
local launcher    = home .. "/.config/rofi/launcher/launcher.sh"
local audio       = "pavucontrol"
local wifi        = home .. "/.config/rofi/wifi/wifi.sh"
local clipboard   = home .. "/.config/rofi/clipboard/launcher.sh"
local shortcut    = home .. "/.config/rofi/shortcut/script.sh"
local wallselect  = home .. "/.config/rofi/wallselect/script.sh"

------------------
-- AUTOSTART
------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("quickshell")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("udiskie -a -n")
    hl.exec_cmd("udiskie --tray --automount")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("easyeffects --hide-window --service-mode")
    hl.exec_cmd("hyprctl setcursor BreezeX-Black 30")
end)

------------------------------
-- ENVIRONMENT VARIABLES
------------------------------
hl.env("HYPRCURSOR_THEME", "BreezeX-Black")
hl.env("HYPRCURSOR_SIZE", "30")
hl.env("XDG_DATA_DIRS", home .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("MOZ_WEBRENDER", "1")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GDK_BACKEND", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland")

---------------------
-- LOOK AND FEEL
---------------------
hl.config({
    general = {
        gaps_in          = 6,
        gaps_out         = 10,
        border_size      = 2,

        col = {
            active_border   = { colors = { "rgb(89b4fa)", "rgb(313244)", "rgb(89b4fa)" }, angle = 31 },
            inactive_border = { colors = { "rgb(24273A)", "rgb(24273A)", "rgb(24273A)" } },
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },

        blur = {
            enabled           = true,
            size              = 3,
            passes            = 3,
            ignore_opacity    = true,
            noise             = 0.08,
            contrast          = 1.5,
            xray              = false,
            new_optimizations = true,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Curves & Animations
hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

hl.animation({ leaf = "windows",    enabled = true, speed = 7,  bezier = "myBezier" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 7,  bezier = "myBezier", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7,  bezier = "myBezier", style = "slide" })
hl.animation({ leaf = "border",     enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "fade",       enabled = true, speed = 7,  bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6,  bezier = "myBezier", style = "slide" })

-- Layouts
hl.config({
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 1,
        disable_hyprland_logo   = true,
    },
})

-------------
-- INPUT
-------------
hl.config({
    input = {
        kb_layout    = "us",
        kb_variant   = "",
        kb_model     = "",
        kb_options   = "",
        kb_rules     = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = true,
            tap_to_click   = true,
        },
    },
})

-- Gestures
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Per-device config
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

-------------------
-- KEYBINDINGS
-------------------
local mainMod = "SUPER"

hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(wifi))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Relative workspace switching
hl.bind(mainMod .. " + left",  hl.dsp.focus({ workspace = "r-1" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ workspace = "r+1" }))

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume, mic mute, and LCD brightness
hl.bind("F3",                     hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"),  { repeating = true, locked = true })
hl.bind("F2",                     hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),         { repeating = true, locked = true })
hl.bind("F1",                     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),        { locked = true })
hl.bind("XF86AudioRaiseVolume",   hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"),  { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume",   hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),         { repeating = true, locked = true })
hl.bind("XF86AudioMute",          hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),        { locked = true })
hl.bind("XF86AudioMicMute",       hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),      { locked = true })
hl.bind("F20",                    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),      { locked = true })
hl.bind("F5",                     hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 2%+"),                     { repeating = true, locked = true })
hl.bind("F4",                     hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 2%-"),                     { repeating = true, locked = true })
hl.bind("XF86MonBrightnessUp",    hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 2%+"),                     { repeating = true, locked = true })
hl.bind("XF86MonBrightnessDown",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 2%-"),                     { repeating = true, locked = true })

-- Multimedia playback controls (playerctl)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Screenshots (iNiR Quickshell Region Selector)
hl.bind("Print", hl.dsp.exec_cmd("qs ipc call screenshot open"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd("qs ipc call screenshot copy"))

-- Session menu
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("qs ipc call session toggle"))

--------------------
-- WINDOW RULES
--------------------
hl.window_rule({
    name           = "kitty-suppress-maximize",
    match          = { class = "^(kitty)$" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "loupe-float",
    match = { class = "^(org\\.gnome\\.Loupe)$" },
    float = true,
})

-------------------------------
-- GAME MODE / PASSTHROUGH
-------------------------------
-- WIN + F1 to toggle game mode (passthrough all keys to application)
hl.bind(mainMod .. " + F1", hl.dsp.submap("gamemode"))

hl.define_submap("gamemode", function()
    -- WIN + F1 to exit game mode and return to normal
    hl.bind(mainMod .. " + F1", hl.dsp.submap("reset"))
end)

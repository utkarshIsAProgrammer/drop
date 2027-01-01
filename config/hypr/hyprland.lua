-- velvet · Complete Minimal Hyprland 0.57.2 (Lua) + Matugen Config
-- Auto-colored live by velvet-wall via ~/.config/hypr/theme.lua

package.loaded["theme"] = nil
local ok, t = pcall(require, "theme")
local active_border = (ok and t.primary and t.secondary and t.outline)
    and {
        colors = {
            "rgba(" .. t.primary:gsub("#", "") .. "ee)",
            "rgba(" .. t.secondary:gsub("#", "") .. "aa)",
            "rgba(" .. t.outline:gsub("#", "") .. "55)",
            "rgba(" .. t.primary:gsub("#", "") .. "ee)",
        },
        angle = 45,
    }
    or "rgba(c8bfffcc)"
local inactive_border = "rgba(00000000)"

------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@60",
    position = "0x0",
    scale    = 1,
})

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "kitty -e yazi"
local browser     = "brave"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    -- hl.exec_cmd("xfsettingsd")  -- not needed: GTK reads ~/.config/gtk-*/settings.ini directly
    hl.exec_cmd("quickshell")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("udiskie --no-tray")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    hl.exec_cmd("velvet-power-sync")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_THEME", "Bibata-Material-Classic")
hl.env("HYPRCURSOR_THEME", "Bibata-Material-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QS_NO_RELOAD_POPUP", "1")
-- Let GTK3, GTK4, portals and file dialogs follow gsettings / settings.ini dynamically (dark & light)
hl.env("GTK_USE_PORTAL", "1")

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in     = 2,
        gaps_out    = 2,
        border_size = 2,

        col = {
            active_border   = active_border,
            inactive_border = inactive_border,
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 12,
        rounding_power   = 2,
        active_opacity   = 0.92,
        inactive_opacity = 0.88,

        shadow = {
            enabled = false, -- preserves iGPU & battery
        },

        blur = {
            enabled           = true,
            size              = 14,
            passes            = 4,
            vibrancy          = 0.24,
            vibrancy_darkness = 0.05,
            contrast          = 1.04,
            brightness        = 0.98,
            noise             = 0.004,
            new_optimizations = true,
            ignore_opacity    = true,
            xray              = false,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        disable_scale_notification = true,
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
        animate_manual_resizes    = true,
        animate_mouse_windowdragging = true,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        repeat_rate  = 40,
        repeat_delay = 250,

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            disable_while_typing = true,
        },
    },
})

-- VELVET_ANIM_START:silk:1.0
hl.curve("velvet", { type = "bezier", points = { {0.16,1.0},{0.30,1.0} } })
hl.curve("silk",   { type = "bezier", points = { {0.22,1.0},{0.36,1.0} } })
hl.curve("spring", { type = "bezier", points = { {0.16,1.0},{0.30,1.0} } })
hl.curve("quick",  { type = "bezier", points = { {0.25, 0.0}, {0.20, 1.0} } })
hl.curve("exit",   { type = "bezier", points = { {0.40, 0.0}, {1.00, 1.0} } })
hl.animation({ leaf = "global",           enabled = true, speed = 3.8, bezier = "velvet" })
hl.animation({ leaf = "windows",          enabled = true, speed = 3.8, bezier = "spring", style = "popin 86%" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3.8, bezier = "spring", style = "popin 86%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 3.0, bezier = "exit",   style = "popin 90%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 3.8, bezier = "silk" })
hl.animation({ leaf = "border",           enabled = true, speed = 3.8, bezier = "silk" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3.0, bezier = "quick" })
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 3.0, bezier = "silk" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 3.0, bezier = "exit" })
hl.animation({ leaf = "fadeSwitch",       enabled = true, speed = 3.0, bezier = "silk" })
hl.animation({ leaf = "fadeDim",          enabled = true, speed = 3.0, bezier = "silk" })
hl.animation({ leaf = "layers",           enabled = true, speed = 3.8, bezier = "velvet", style = "popin 92%" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3.8, bezier = "velvet", style = "popin 92%" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 3.0, bezier = "exit",   style = "popin 92%" })
hl.animation({ leaf = "fadeLayers",       enabled = true, speed = 3.0, bezier = "silk" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 3.8, bezier = "silk",   style = "slidefade 12%" })
hl.animation({ leaf = "workspacesIn",     enabled = true, speed = 3.8, bezier = "silk",   style = "slidefade 12%" })
hl.animation({ leaf = "workspacesOut",    enabled = true, speed = 3.8, bezier = "silk",   style = "slidefade 12%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.8, bezier = "velvet", style = "slidefadevert 16%" })
-- VELVET_ANIM_END

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- velvet pill IPC shortcuts (one clean bind per action)
hl.bind(mainMod .. " + Space",     hl.dsp.exec_cmd("quickshell ipc call velvet toggle"))
hl.bind(mainMod .. " + comma",     hl.dsp.exec_cmd("quickshell ipc call velvet tab settings"))
hl.bind(mainMod .. " + Tab",       hl.dsp.exec_cmd("quickshell ipc call velvet tab win"))
hl.bind(mainMod .. " + A",         hl.dsp.exec_cmd("quickshell ipc call velvet tab ctrl"))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("quickshell ipc call velvet tab clip"))
hl.bind(mainMod .. " + SHIFT + BackSpace", hl.dsp.exec_cmd("quickshell ipc call velvet wipeClip"))
hl.bind(mainMod .. " + period",    hl.dsp.exec_cmd("quickshell ipc call velvet tab emoji"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("quickshell ipc call velvet tab notif"))
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd("quickshell ipc call velvet tab cal"))
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd("quickshell ipc call velvet tab wall"))
hl.bind(mainMod .. " + K",         hl.dsp.exec_cmd("quickshell ipc call velvet tab keys"))
hl.bind(mainMod .. " + X",         hl.dsp.exec_cmd("quickshell ipc call velvet tab power"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("velvet-wall next"))

-- Core apps
hl.bind(mainMod .. " + H",         hl.dsp.exec_cmd("quickshell ipc call velvet hoverPill"))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("thunar"))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(browser .. " --incognito"))
hl.bind(mainMod .. " + M",      hl.dsp.exec_cmd("velvet-sysmon"))

hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd("hyprlock"))

-- Window actions
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("velvet-pin"))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
hl.bind(mainMod .. " + ALT + left",  hl.dsp.group.prev())
hl.bind(mainMod .. " + ALT + right", hl.dsp.group.next())
hl.bind(mainMod .. " + BackSpace",   hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())

-- Screenshots & color picker
hl.bind("Print",                   hl.dsp.exec_cmd("velvet-shot region"))
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd("velvet-shot full"))
hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd("velvet-shot edit"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))

-- Focus, move, resize (100% keyboard-driven)
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

hl.bind(mainMod .. " + CTRL + left",  hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }),  { repeating = true })
hl.bind(mainMod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0, y = 40, relative = true }),  { repeating = true })

-- Workspaces 1..9
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Mouse scroll & drag/resize
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Hardware keys (live inline pill OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ && quickshell ipc call velvet osdVolume"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && quickshell ipc call velvet osdVolume"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && quickshell ipc call velvet osdVolume"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),                                           { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && quickshell ipc call velvet osdBrightness"),              { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && quickshell ipc call velvet osdBrightness"),              { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name   = "thunar-dialogs",
    match  = {
        class = "^([Tt]hunar)$",
        title = "^(Rename.*|File Operation Progress|Confirm to replace files)$",
    },
    float  = true,
    center = true,
})

-- Keep Brave, Vivaldi and GTK file choosers opaque so the wallpaper doesn't bleed through and tint Velvet colors
hl.window_rule({
    name    = "brave-exact-colors",
    match   = { class = "^(brave-browser|Brave-browser|vivaldi-stable|Vivaldi-stable)$" },
    opacity = "1.0 override 1.0 override",
})

hl.window_rule({
    name    = "filechooser-exact-colors",
    match   = { class = "^([Xx]dg-desktop-portal-gtk|[Tt]hunar)$" },
    opacity = "1.0 override 1.0 override",
})

hl.window_rule({
    name   = "pip-float-pin",
    match  = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float  = true,
    pin    = true,
})

hl.window_rule({
    name   = "utility-dialogs",
    match  = { class = "^(qt6ct|qt5ct|pavucontrol|nm-connection-editor|org\\.kde\\.polkit-kde-authentication-agent-1)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name      = "velvet-sysmon",
    match     = { class = "^(velvet-btop)$" },
    float     = true,
    center    = true,
    workspace = "special:sys silent",
})

hl.layer_rule({
    name  = "velvet-blur",
    match = { namespace = "^velvet$" },
    blur  = true,
    ignore_alpha = 0.17,
    no_anim = true,
})

hl.layer_rule({
    name  = "velvet-scrim",
    match = { namespace = "^velvet-scrim$" },
    blur  = false,
    ignore_alpha = 0,
    no_anim = true,
})

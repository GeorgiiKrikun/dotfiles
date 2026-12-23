--###############
--## MONITORS ###
--###############

local function read_hostname()
    local f = io.open("/etc/hostname", "r")
    if not f then
        return ""
    end
    local name = (f:read("*l") or ""):gsub("%s+$", "")
    f:close()
    return name
end

local is_work_laptop = read_hostname() == "georgii-laptop"

-- HiDPI laptop panel only. Unmatched on other machines, so they keep the fallback.
hl.monitor({
    output = "desc:Samsung Display Corp. 0x414D",
    mode = "3456x2160@60",
    position = "0x0",
    scale = 2,
    bitdepth = 8,
    cm = "srgb",
    supports_hdr = 0,
    supports_wide_color = 0,
})

hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1,
})

--##################
--## AUTOSTART    ###
--##################

--############################
--## ENVIRONMENT VARIABLES ###
--############################

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

--####################
--## LOOK AND FEEL ###
--####################

hl.curve("easeOut", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 5,
    bezier = "easeOut",
})
hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 5,
    bezier = "default",
    style = "popin 80%",
})
hl.animation({
    leaf = "border",
    enabled = true,
    speed = 8,
    bezier = "default",
})
hl.animation({
    leaf = "fade",
    enabled = true,
    speed = 5,
    bezier = "default",
})
hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 4,
    bezier = "default",
})

local mainMod = "SUPER"
local terminal = "kitty"
local noctalia = "noctalia msg "
local menu = noctalia .. "panel-toggle launcher"

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
-- Maximize: fills the usable area (keeps the bar/gaps), unlike true fullscreen.
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())

-- Noctalia panels
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd(noctalia .. "settings-toggle"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(noctalia .. "panel-toggle clipboard"))
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd(noctalia .. "panel-toggle session"))

hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + CTRL + L", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + H", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + K", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + J", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { repeating = true })

hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "d" }))

local function moveCurrentWorkspaceToRelativeMonitor(delta)
    local monitors = hl.get_monitors()
    if #monitors < 2 then
        return
    end

    table.sort(monitors, function(a, b)
        if a.x ~= b.x then
            return a.x < b.x
        end
        return a.y < b.y
    end)

    local current = hl.get_active_monitor()
    local idx = 1
    for i, mon in ipairs(monitors) do
        if mon.id == current.id then
            idx = i
            break
        end
    end

    local target = monitors[((idx - 1 + delta) % #monitors) + 1]
    hl.dispatch(hl.dsp.workspace.move({ monitor = target }))
end

hl.bind(mainMod .. " + SHIFT + comma", function()
    moveCurrentWorkspaceToRelativeMonitor(-1)
end)
hl.bind(mainMod .. " + SHIFT + period", function()
    moveCurrentWorkspaceToRelativeMonitor(1)
end)

hl.bind(mainMod .. " + 1", hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + 2", hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + 3", hl.dsp.focus({ workspace = 3 }))
hl.bind(mainMod .. " + 4", hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + 5", hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + 6", hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + 7", hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + 8", hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + 9", hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))

hl.bind(mainMod .. " + I", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + U", hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }))
hl.bind(mainMod .. " + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }))
hl.bind(mainMod .. " + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }))
hl.bind(mainMod .. " + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }))
hl.bind(mainMod .. " + SHIFT + 5", hl.dsp.window.move({ workspace = 5 }))
hl.bind(mainMod .. " + SHIFT + 6", hl.dsp.window.move({ workspace = 6 }))
hl.bind(mainMod .. " + SHIFT + 7", hl.dsp.window.move({ workspace = 7 }))
hl.bind(mainMod .. " + SHIFT + 8", hl.dsp.window.move({ workspace = 8 }))
hl.bind(mainMod .. " + SHIFT + 9", hl.dsp.window.move({ workspace = 9 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

hl.bind(mainMod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mainMod .. " + SHIFT + U", hl.dsp.window.move({ workspace = "e-1" }))

hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

-- Screenshots: saved to ~/Pictures and copied to the clipboard
-- ([shell.screenshot] in noctalia/config.toml).
hl.bind("Print", hl.dsp.exec_cmd(noctalia .. "screenshot-region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(noctalia .. "screenshot-fullscreen"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(noctalia .. "screenshot-region --annotate"))

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 5"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 5"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pamixer -t"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pamixer --default-source -t"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { locked = true, repeating = true })

-- Border colours come from Noctalia's palette. It writes noctalia.lua next to
-- this file (git-ignored) on its first run; until then the defaults apply.
pcall(function() require("noctalia").apply_theme() end)

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        layout = "dwindle",
        allow_tearing = false,
    },
    decoration = {
        rounding = 20,
        rounding_power = 2,
        blur = {
            enabled = true,
            xray = true,
            size = 3,
            passes = 2,
            vibrancy = 0.1696,
        },
        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = "rgba(1a1a1aee)",
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        enable_swallow = true,
        swallow_regex = "^(kitty)$",
    },
    cursor = {
        -- Intel eDP + scale 2 leaves the panel black if the cursor plane is used.
        no_hardware_cursors = is_work_laptop and 1 or 2,
    },
    render = {
        -- Panel autodimming / HDR switch can blank eDP while DP stays fine.
        send_content_type = not is_work_laptop,
        cm_auto_hdr = is_work_laptop and 0 or 1,
    },
    --############
    --## INPUT ###
    --############
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:win_space_toggle",
        follow_mouse = 1,
        sensitivity = 0,
        accel_profile = "flat",
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.window_rule{
    name = "Zoom",
    match = {
        class = "[Zz]oom"
    },
    float = true,
}

hl.window_rule({
    name = "Noctalia settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size = "monitor_w*0.5625 monitor_h*0.85",
})

-- Maximized (SUPER+M) fills the screen edge to edge: no gaps, border or rounding,
-- so it looks different from a lone tiled window. f[1] matches a workspace that
-- has a maximized window; floating windows on it keep their look.
hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0 })
hl.window_rule({
    name = "maximized-flat",
    match = { float = false, workspace = "f[1]" },
    border_size = 0,
    rounding = 0,
})

-- Noctalia animates its own surfaces; Hyprland's layer animations on top glitch.
local noctaliaLayers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
hl.layer_rule({
    name = "noctalia-no-anim",
    match = { namespace = noctaliaLayers },
    no_anim = true,
})
hl.layer_rule({
    name = "noctalia-blur",
    match = { namespace = noctaliaLayers },
    ignore_alpha = 0.5,
    blur = true,
    blur_popups = true,
})

hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("bash -c \"sleep 10 && /home/georgii/software/dotfiles/configs/hypr/connect-headphones.sh\"")
end)



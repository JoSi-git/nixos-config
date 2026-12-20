local mod = "SUPER"

-- Descriptions are what `hyprctl binds -j` reports back, so they feed both the
-- system window in quickshell and show-keybinds. Binds that share a modifier
-- set and a description are shown as one entry there.

----------------------------------------------------------------- launchers --

hl.bind(mod .. " + F1", hl.dsp.exec_cmd("qs ipc -p ~/.config/quickshell call sysinfo toggle"),
    { desc = "System info & keybinds" })
hl.bind(mod .. " + B", hl.dsp.exec_cmd("firefox"), { desc = "Firefox" })
hl.bind(mod .. " + T", hl.dsp.exec_cmd("kitty"), { desc = "Terminal" })
hl.bind(mod .. " + E", hl.dsp.exec_cmd("nemo"), { desc = "File manager" })
hl.bind(mod .. " + D", hl.dsp.exec_cmd("rofi -show drun || pkill rofi"), { desc = "App launcher" })
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd("webcord --enable-features=UseOzonePlatform --ozone-platform=wayland"),
    { desc = "Webcord" })
hl.bind(mod .. " + L", hl.dsp.exec_cmd("hyprlock"), { desc = "Lock screen" })
hl.bind(mod .. " + SHIFT + Escape", hl.dsp.exec_cmd("power-menu"), { desc = "Power menu" })
hl.bind(mod .. " + C", hl.dsp.exec_cmd("hyprpicker -a"), { desc = "Pick color" })
hl.bind(mod .. " + W", hl.dsp.exec_cmd("wallpaper-picker"), { desc = "Wallpaper picker" })
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd("toggle_waybar"), { desc = "Toggle bar" })
hl.bind(mod .. " + Space", hl.dsp.exec_cmd("toggle_float"), { desc = "Toggle floating" })
hl.bind(mod .. " + equal", hl.dsp.exec_cmd("woomer"), { desc = "Zoom" })
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload && sleep 0.5 && waypaper --restore"),
    { desc = "Reload Hyprland" })
hl.bind(mod .. " + V", hl.dsp.exec_cmd(
    "cliphist list | rofi -dmenu -theme-str 'window {width: 50%;} listview {columns: 1;}' | cliphist decode | wl-copy"
), { desc = "Clipboard history" })

hl.bind("ALT + E", hl.dsp.exec_cmd("[float; size 1111 700] nemo"), { desc = "File manager (floating)" })
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("[float; size 925 615] waypaper"), { desc = "Waypaper" })
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("[workspace 5 silent] SoundWireServer"), { desc = "SoundWire server" })
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("[workspace 9] missioncenter"), { desc = "Mission Center" })

hl.bind("Print", hl.dsp.exec_cmd("quickshell -c ~/.config/quickshell/HyprQuickShot -n"), { desc = "Screenshot" })
hl.bind(mod .. " + TAB", hl.dsp.exec_cmd("qs ipc -p ~/.config/quickshell/Overview call overview toggle"),
    { desc = "Workspace overview" })

------------------------------------------------------------ window control --

hl.bind(mod .. " + Q", hl.dsp.window.close(), { desc = "Close window" })
hl.bind(mod .. " + F", hl.dsp.window.fullscreen(), { desc = "Fullscreen" })
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }), { desc = "Maximize" })
hl.bind(mod .. " + P", hl.dsp.window.pseudo(), { desc = "Pseudotile" })
hl.bind(mod .. " + X", hl.dsp.layout("togglesplit"), { desc = "Toggle split" })

hl.bind("CTRL + ALT + up", hl.dsp.focus({ window = "floating" }), { desc = "Focus floating windows" })
hl.bind("CTRL + ALT + down", hl.dsp.focus({ window = "tiled" }), { desc = "Focus tiled windows" })

local directions = {
    { keys = { "left", "h" },  direction = "left",  dx = -80, dy = 0 },
    { keys = { "right", "l" }, direction = "right", dx = 80,  dy = 0 },
    { keys = { "up", "k" },    direction = "up",    dx = 0,   dy = -80 },
    { keys = { "down", "j" },  direction = "down",  dx = 0,   dy = 80 },
}

for _, d in ipairs(directions) do
    for _, key in ipairs(d.keys) do
        -- raise instead of moving focus, since focus follows the mouse
        hl.bind(mod .. " + " .. key, hl.dsp.window.alter_zorder({ mode = "top" }),
            { desc = "Raise window" })

        hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = d.direction }),
            { desc = "Move window" })

        hl.bind(mod .. " + CTRL + " .. key,
            hl.dsp.window.resize({ x = d.dx, y = d.dy, relative = true }),
            { desc = "Resize window" })

        hl.bind(mod .. " + ALT + " .. key,
            hl.dsp.window.move({ x = d.dx, y = d.dy, relative = true }),
            { desc = "Nudge window" })
    end
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, desc = "Drag window" })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, desc = "Resize window (drag)" })

---------------------------------------------------------------- workspaces --

for i = 1, 10 do
    local key = i % 10 -- workspace 10 sits on the 0 key
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }), { desc = "Focus workspace" })
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, silent = true }),
        { desc = "Move window to workspace" })
end

hl.bind(mod .. " + CTRL + c", hl.dsp.window.move({ workspace = "empty" }), { desc = "Move window to empty workspace" })

hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e-1" }), { desc = "Previous workspace" })
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e+1" }), { desc = "Next workspace" })

--------------------------------------------------------------------- media --

-- volume and brightness are in 30-swayosd.lua
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { desc = "Play / pause" })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { desc = "Next track" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { desc = "Previous track" })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { desc = "Stop playback" })

hl.bind("XF86Launch1", hl.dsp.exec_cmd("kitty --hold fastfetch"), { desc = "Fastfetch (ROG key)" })

local mod = "SUPER"

----------------------------------------------------------------- launchers --

hl.bind(mod .. " + F1", hl.dsp.exec_cmd("show-keybinds"))
hl.bind(mod .. " + B", hl.dsp.exec_cmd("firefox"))
hl.bind(mod .. " + T", hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("nemo"))
hl.bind(mod .. " + D", hl.dsp.exec_cmd("rofi -show drun || pkill rofi"))
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd("webcord --enable-features=UseOzonePlatform --ozone-platform=wayland"))
hl.bind(mod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mod .. " + SHIFT + Escape", hl.dsp.exec_cmd("power-menu"))
hl.bind(mod .. " + C", hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind(mod .. " + W", hl.dsp.exec_cmd("wallpaper-picker"))
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd("toggle_waybar"))
hl.bind(mod .. " + Space", hl.dsp.exec_cmd("toggle_float"))
hl.bind(mod .. " + equal", hl.dsp.exec_cmd("woomer"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload && sleep 0.5 && waypaper --restore"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd(
    "cliphist list | rofi -dmenu -theme-str 'window {width: 50%;} listview {columns: 1;}' | cliphist decode | wl-copy"
))

hl.bind("ALT + E", hl.dsp.exec_cmd("[float; size 1111 700] nemo"))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("[float; size 925 615] waypaper"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("[workspace 5 silent] SoundWireServer"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("[workspace 9] missioncenter"))

hl.bind("Print", hl.dsp.exec_cmd("quickshell -c ~/.config/quickshell/HyprQuickShot -n"))
hl.bind(mod .. " + TAB", hl.dsp.exec_cmd("qs ipc -p ~/.config/quickshell/Overview call overview toggle"))

------------------------------------------------------------ window control --

hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + X", hl.dsp.layout("togglesplit"))

hl.bind("CTRL + ALT + up", hl.dsp.focus({ window = "floating" }))
hl.bind("CTRL + ALT + down", hl.dsp.focus({ window = "tiled" }))

local directions = {
    { keys = { "left", "h" },  direction = "left",  dx = -80, dy = 0 },
    { keys = { "right", "l" }, direction = "right", dx = 80,  dy = 0 },
    { keys = { "up", "k" },    direction = "up",    dx = 0,   dy = -80 },
    { keys = { "down", "j" },  direction = "down",  dx = 0,   dy = 80 },
}

for _, d in ipairs(directions) do
    for _, key in ipairs(d.keys) do
        -- raise instead of moving focus, since focus follows the mouse
        hl.bind(mod .. " + " .. key, hl.dsp.window.alter_zorder({ mode = "top" }))

        hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = d.direction }))

        hl.bind(mod .. " + CTRL + " .. key,
            hl.dsp.window.resize({ x = d.dx, y = d.dy, relative = true }))

        hl.bind(mod .. " + ALT + " .. key,
            hl.dsp.window.move({ x = d.dx, y = d.dy, relative = true }))
    end
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

---------------------------------------------------------------- workspaces --

for i = 1, 10 do
    local key = i % 10 -- workspace 10 sits on the 0 key
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, silent = true }))
end

hl.bind(mod .. " + CTRL + c", hl.dsp.window.move({ workspace = "empty" }))

hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e+1" }))

--------------------------------------------------------------------- media --

-- volume and brightness are in 30-swayosd.lua
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"))

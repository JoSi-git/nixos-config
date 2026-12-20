hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { desc = "Toggle mute" })

-- locked: works on the lock screen, repeating: holding repeats
local function volume(desc) return { locked = true, repeating = true, desc = desc } end
local function locked(desc) return { locked = true, desc = desc } end

hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("swayosd-client --output-volume +2 --max-volume=100"), volume("Volume up"))
hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("swayosd-client --output-volume -2"), volume("Volume down"))
hl.bind("SUPER + f11",
    hl.dsp.exec_cmd("swayosd-client --output-volume +2 --max-volume=100"), volume("Volume up"))
hl.bind("SUPER + f12",
    hl.dsp.exec_cmd("swayosd-client --output-volume -2"), volume("Volume down"))

hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd("swayosd-client --brightness +5"), locked("Brightness up"))
hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd("swayosd-client --brightness -5"), locked("Brightness down"))
hl.bind("SUPER + XF86MonBrightnessUp",
    hl.dsp.exec_cmd("brightnessctl set 100%"), locked("Brightness max"))
hl.bind("SUPER + XF86MonBrightnessDown",
    hl.dsp.exec_cmd("brightnessctl set 0%"), locked("Brightness off"))

-- on release, so the OSD shows the state the lock moved into
local function on_release(desc) return { release = true, desc = desc } end

hl.bind("CAPS + Caps_Lock", hl.dsp.exec_cmd("swayosd-client --caps-lock"), on_release("Caps lock OSD"))
hl.bind("Scroll_Lock", hl.dsp.exec_cmd("swayosd-client --scroll-lock"), on_release("Scroll lock OSD"))
hl.bind("Num_Lock", hl.dsp.exec_cmd("swayosd-client --num-lock"), on_release("Num lock OSD"))

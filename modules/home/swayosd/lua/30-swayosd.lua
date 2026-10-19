hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"))

-- locked: works on the lock screen, repeating: holding repeats
local volume = { locked = true, repeating = true }

hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("swayosd-client --output-volume +2 --max-volume=100"), volume)
hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("swayosd-client --output-volume -2"), volume)
hl.bind("SUPER + f11",
    hl.dsp.exec_cmd("swayosd-client --output-volume +2 --max-volume=100"), volume)
hl.bind("SUPER + f12",
    hl.dsp.exec_cmd("swayosd-client --output-volume -2"), volume)

hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd("swayosd-client --brightness raise 5%+"), { locked = true })
hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd("swayosd-client --brightness lower 5%-"), { locked = true })
hl.bind("SUPER + XF86MonBrightnessUp",
    hl.dsp.exec_cmd("brightnessctl set 100%"), { locked = true })
hl.bind("SUPER + XF86MonBrightnessDown",
    hl.dsp.exec_cmd("brightnessctl set 0%"), { locked = true })

-- on release, so the OSD shows the state the lock moved into
local on_release = { release = true }

hl.bind("CAPS + Caps_Lock", hl.dsp.exec_cmd("swayosd-client --caps-lock"), on_release)
hl.bind("Scroll_Lock", hl.dsp.exec_cmd("swayosd-client --scroll-lock"), on_release)
hl.bind("Num_Lock", hl.dsp.exec_cmd("swayosd-client --num-lock"), on_release)

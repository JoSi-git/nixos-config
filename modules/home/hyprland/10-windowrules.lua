------------------------------------------------------------------- floating --

local float_by_class = {
    "^(Viewnior)$",
    "^(imv)$",
    "^(Audacious)$",
    "^(org.gnome.Calculator)$",
    "^(org.gnome.FileRoller)$",
    "^(SoundWireServer)$",
    "^(.sameboy-wrapped)$",

    -- dialogs and temporary windows
    "^(file_progress)$",
    "^(confirm)$",
    "^(dialog)$",
    "^(notification)$",
    "^(error)$",
    "^(confirmreset)$",
}

for _, class in ipairs(float_by_class) do
    hl.window_rule({ match = { class = class }, float = true })
end

local float_by_title = {
    "^(branchdialog)$",
    "^(Confirm to replace files)$",
    "^(File Operation Progress)$",
    "^(Open File)$",
    "^(File Upload)$",
}

for _, title in ipairs(float_by_title) do
    hl.window_rule({ match = { title = title }, float = true })
end

hl.window_rule({ match = { class = "^(mpv)$" }, float = true, idle_inhibit = "focus" })
hl.window_rule({ match = { class = ".*" }, idle_inhibit = "fullscreen" })

--------------------------------------------------------------------- pinned --

hl.window_rule({ match = { class = "^(rofi)$" }, pin = true })
hl.window_rule({ match = { class = "^(waypaper)$" }, pin = true })

------------------------------------------------------- workspace assignment --

hl.window_rule({ match = { class = "^(Spotify)$" }, workspace = 5 })
hl.window_rule({ match = { class = "^([Vv]esktop)$" }, workspace = 3 })

-------------------------------------------------------------------- firefox --

hl.window_rule({
    match = { title = "^(Firefox — Sharing Indicator)$" },
    float = true,
    move  = "0 0",
})

hl.window_rule({
    match   = { title = "^(Picture-in-Picture)$" },
    float   = true,
    pin     = true,
    opacity = "1.0 override",
})

------------------------------------------------------------ file operations --

hl.window_rule({ match = { class = "^(download)$" }, float = true, center = true })

-------------------------------------------------------- opacity overrides  --

local opaque_by_title = { "^(.*imv.*)$", "^(.*mpv.*)$" }
for _, title in ipairs(opaque_by_title) do
    hl.window_rule({ match = { title = title }, opacity = "1.0 override" })
end

local opaque_by_class = { "^(Aseprite)$", "^(Unity)$", "^(zen)$", "^(evince)$" }
for _, class in ipairs(opaque_by_class) do
    hl.window_rule({ match = { class = class }, opacity = "1.0 override" })
end

--------------------------------------------------------- sized utility apps --

local sized_centered = {
    { class = "^(.blueman-manager-wrapped)$",   size = "800 500" },
    { class = "^(org.twosheds.iwgtk)$",         size = "800 500" },
    { class = "^(org.pulseaudio.pavucontrol)$", size = "800 500" },
}

for _, app in ipairs(sized_centered) do
    hl.window_rule({
        match  = { class = app.class },
        float  = true,
        center = true,
        size   = app.size,
    })
end

hl.window_rule({
    match = { class = "^(com.gabm.satty)$" },
    float = true,
    size  = "1280 720",
})

------------------------------------------------------------------- winboat --

local winboat = "^(winboat.*|Microsoft Word|Microsoft Outlook|Microsoft Excel|Microsoft PowerPoint|File Explorer|wlfreerdp)$"

hl.window_rule({
    match            = { class = winboat },
    suppress_event   = "maximize fullscreen activate activatefocus",
    fullscreen       = true,
    no_initial_focus = true,
})

------------------------------------------------------ xwayland video bridge --

hl.window_rule({
    match            = { class = "^(xwaylandvideobridge)$" },
    opacity          = "0.0 override",
    no_anim          = true,
    no_initial_focus = true,
    no_blur          = true,
    max_size         = "1 1",
})

----------------------------------------------------------------- force_rgbx --

-- On for every XWayland window, off again for winboat. Two rules because
-- matching is RE2, which has no negative lookahead.
hl.window_rule({
    name  = "xwayland-force-rgbx",
    match = { xwayland = true },
    force_rgbx = true,
})
hl.window_rule({
    name  = "xwayland-force-rgbx-except-winboat",
    match = { xwayland = true, class = "^winboat-.*$" },
    force_rgbx = false,
})

------------------------------------------------------------------- general --

hl.window_rule({ match = { float = true }, center = true })
hl.window_rule({ match = { class = "^(dialog)$" }, center = true })

-- Resolve's menus/popups are plain floating xwayland windows; let Qt place them
hl.window_rule({ match = { class = "^(resolve)$", float = true }, center = false })

-- remove context menu transparency
hl.window_rule({ match = { class = ".*", title = ".*" }, opaque = true })

-------------------------------------------------------------------- tearing --

-- Minecraft presents as fast as it renders instead of waiting for vblank.
-- App ID comes from the SDL3 client ("App ID: com.mojang.minecraft").
hl.window_rule({ match = { class = "^(com\\.mojang\\.minecraft)$" }, immediate = true })

hl.config({
    animations = {
        enabled = true,
    },
})

hl.curve("wind",        { type = "bezier", points = { { 0.05, 0.85 }, { 0.03, 0.97 } } })
hl.curve("winIn",       { type = "bezier", points = { { 0.07, 0.88 }, { 0.04, 0.99 } } })
hl.curve("winOut",      { type = "bezier", points = { { 0.20, -0.15 }, { 0, 1 } } })
hl.curve("liner",       { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })
hl.curve("md3_decel",   { type = "bezier", points = { { 0.05, 0.80 }, { 0.10, 0.97 } } })
hl.curve("md3_accel",   { type = "bezier", points = { { 0.20, 0 }, { 0.80, 0.08 } } })
hl.curve("easeOutCirc", { type = "bezier", points = { { 0, 0.48 }, { 0.38, 1 } } })
hl.curve("menu_decel",  { type = "bezier", points = { { 0.05, 0.82 }, { 0, 1 } } })
hl.curve("menu_accel",  { type = "bezier", points = { { 0.20, 0 }, { 0.82, 0.10 } } })

local animations = {
    { leaf = "windowsIn",        speed = 2.4, bezier = "winIn",       style = "slide" },
    { leaf = "windowsOut",       speed = 2.1, bezier = "easeOutCirc" },
    { leaf = "windowsMove",      speed = 2.3, bezier = "wind",        style = "slide" },
    { leaf = "fade",             speed = 1.4, bezier = "md3_decel" },
    { leaf = "layersIn",         speed = 1.4, bezier = "menu_decel",  style = "slide" },
    { leaf = "layersOut",        speed = 1.2, bezier = "menu_accel" },
    { leaf = "fadeLayersIn",     speed = 1.2, bezier = "menu_decel" },
    { leaf = "fadeLayersOut",    speed = 1.4, bezier = "menu_accel" },
    { leaf = "border",           speed = 1.3, bezier = "liner" },
    { leaf = "borderangle",      speed = 82,  bezier = "liner",       style = "loop" },
    { leaf = "workspaces",       speed = 3.0, bezier = "menu_decel",  style = "slide" },
    { leaf = "specialWorkspace", speed = 1.8, bezier = "md3_decel",   style = "slidefadevert 15%" },
}

for _, a in ipairs(animations) do
    a.enabled = true
    hl.animation(a)
end

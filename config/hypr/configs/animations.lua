-- Smooth 144Hz-tuned Material 3 Animations & Curves

hl.config({
    animations = {
        enabled = true,
    },
})

hl.curve("smoothOut",      { type = "bezier", points = { { 0.16, 1.00 }, { 0.30, 1.00 } } })
hl.curve("smoothInOut",    { type = "bezier", points = { { 0.22, 1.00 }, { 0.36, 1.00 } } })
hl.curve("fadeCurve",      { type = "bezier", points = { { 0.25, 0.80 }, { 0.25, 1.00 } } })
hl.curve("workspaceGlide", { type = "bezier", points = { { 0.18, 0.90 }, { 0.24, 1.00 } } })
hl.curve("gentleSpring",   { type = "spring", mass = 1, stiffness = 260, damping = 28 })

hl.animation({ leaf = "global",           enabled = true, speed = 6.0, bezier = "smoothOut" })
hl.animation({ leaf = "border",           enabled = true, speed = 4.0, bezier = "smoothOut" })
hl.animation({ leaf = "windows",          enabled = true, speed = 4.6, spring = "gentleSpring" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 4.2, spring = "gentleSpring", style = "popin 88%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 3.2, bezier = "smoothOut",    style = "popin 90%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 4.6, spring = "gentleSpring" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3.6, bezier = "fadeCurve" })
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 3.2, bezier = "fadeCurve" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 2.8, bezier = "fadeCurve" })
hl.animation({ leaf = "layers",           enabled = true, speed = 3.8, bezier = "smoothOut" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3.6, bezier = "smoothOut",      style = "fade" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 2.8, bezier = "smoothOut",      style = "fade" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 4.2, bezier = "workspaceGlide", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.2, bezier = "workspaceGlide", style = "slidevert" })

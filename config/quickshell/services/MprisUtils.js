.pragma library

function pickActivePlayer(players) {
    if (!players) return null
    for (let i = 0; i < players.length; i++) {
        if (players[i] && players[i].isPlaying && (players[i].trackTitle || "").length > 0) return players[i]
    }
    for (let i = 0; i < players.length; i++) {
        if (players[i] && (players[i].trackTitle || "").length > 0) return players[i]
    }
    return null
}

function fmtTime(sec) {
    if (!sec || sec < 0 || !isFinite(sec)) return "0:00"
    const s = Math.floor(sec)
    const h = Math.floor(s / 3600)
    const m = Math.floor((s % 3600) / 60)
    const r = s % 60
    const ss = r < 10 ? "0" + r : String(r)
    if (h > 0) return h + ":" + (m < 10 ? "0" + m : String(m)) + ":" + ss
    return m + ":" + ss
}

function focusPlayer(player, hyprland) {
    if (!player || !hyprland) return
    const desktop = (player.desktopEntry || "").trim().toLowerCase()
    const ident = (player.identity || "").trim().toLowerCase()
    const ttl = (player.trackTitle || "").trim().toLowerCase().slice(0, 20)

    hyprland.refreshToplevels()
    const list = hyprland.toplevels ? hyprland.toplevels.values : []
    const pick = fn => {
        for (let i = 0; i < list.length; i++) {
            const t = list[i]
            if (t && fn(t)) return t
        }
        return null
    }
    const clsOf = t => {
        const a = (t.wayland && t.wayland.appId) ? String(t.wayland.appId) : ""
        const b = (t.lastIpcObject && t.lastIpcObject.class) ? String(t.lastIpcObject.class) : ""
        const c = (t.lastIpcObject && t.lastIpcObject.initialClass) ? String(t.lastIpcObject.initialClass) : ""
        return (a + " " + b + " " + c).toLowerCase()
    }
    const ttlOf = t => String(t.title || (t.lastIpcObject && t.lastIpcObject.title) || "").toLowerCase()

    const match =
        (desktop && pick(t => clsOf(t).includes(desktop))) ||
        (ident && pick(t => clsOf(t).includes(ident))) ||
        (desktop && pick(t => ttlOf(t).includes(desktop))) ||
        (ident && pick(t => ttlOf(t).includes(ident))) ||
        (ttl && pick(t => ttlOf(t).includes(ttl)))

    if (match && match.address) {
        const addr = String(match.address)
        const hex = addr.startsWith("0x") ? addr : ("0x" + addr)
        const tws = match.workspace ? match.workspace.id : (match.lastIpcObject && match.lastIpcObject.workspace ? match.lastIpcObject.workspace.id : -1)
        const fw = hyprland.focusedWorkspace ? hyprland.focusedWorkspace.id : -1
        if (tws > 0 && tws !== fw) hyprland.dispatch("hl.dsp.focus({ workspace = " + tws + " })")
        hyprland.dispatch('hl.dsp.focus({ window = "address:' + hex + '" })')
    } else if (player.canRaise) {
        player.raise()
    }
}

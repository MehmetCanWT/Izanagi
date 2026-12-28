import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import ".."

Scope {
    id: svc
    property bool active: false
    property real posSec: 0

    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = svc.players
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying && (list[i].trackTitle || "").length > 0) return list[i]
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i] && (list[i].trackTitle || "").length > 0) return list[i]
        }
        return null
    }

    readonly property bool hasMedia: player !== null
    readonly property bool isPlaying: hasMedia && player.isPlaying
    readonly property string title: player ? (player.trackTitle || "").trim() : ""
    readonly property string artist: player ? (player.trackArtist || "").trim() : ""
    readonly property string album: player ? (player.trackAlbum || "").trim() : ""
    readonly property string rawArtUrl: (player && player.trackArtUrl) ? String(player.trackArtUrl) : ""
    readonly property string artUrl: /\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(rawArtUrl) ? "" : rawArtUrl
    readonly property real lenSec: (player && player.length > 0) ? player.length : 0
    readonly property bool canSeek: !!(player && player.canSeek && lenSec > 0)
    readonly property bool canGoPrevious: !!(player && player.canGoPrevious)
    readonly property bool canGoNext: !!(player && player.canGoNext)
    readonly property bool canTogglePlaying: !!(player && player.canTogglePlaying)

    readonly property string rawDesktop: player ? (player.desktopEntry || "").trim() : ""
    readonly property string rawIdentity: player ? (player.identity || "").trim() : ""
    readonly property string appName: {
        if (rawIdentity.length > 0) return rawIdentity
        if (rawDesktop.length > 0) return rawDesktop.charAt(0).toUpperCase() + rawDesktop.slice(1)
        return "Media Player"
    }
    readonly property string appIcon: {
        const a = rawDesktop ? Theme.appIcon(rawDesktop) : ""
        if (a) return a
        return rawIdentity ? Theme.appIcon(rawIdentity) : ""
    }

    function syncPos() {
        if (!svc.player) {
            svc.posSec = 0
            return
        }
        try { svc.player.positionChanged() } catch (e) {}
        svc.posSec = Math.max(0, Number(svc.player.position) || 0)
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

    function mediaCmd(arg) {
        if (!svc.player) return
        if (arg === "previous" && svc.player.canGoPrevious) svc.player.previous()
        else if (arg === "next" && svc.player.canGoNext) svc.player.next()
        else if (arg === "play-pause" && svc.player.canTogglePlaying) svc.player.togglePlaying()
    }

    function seekTo(sec) {
        if (!svc.canSeek) return
        const target = Math.max(0, Math.min(svc.lenSec, sec))
        svc.player.position = target
        svc.posSec = target
    }

    function focusPlayer() {
        const p = svc.player
        if (!p) return
        const desktop = rawDesktop.toLowerCase()
        const ident = rawIdentity.toLowerCase()
        const ttl = title.toLowerCase().slice(0, 20)

        Hyprland.refreshToplevels()
        const list = Hyprland.toplevels ? Hyprland.toplevels.values : []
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
            const fw = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
            if (tws > 0 && tws !== fw) Hyprland.dispatch("hl.dsp.focus({ workspace = " + tws + " })")
            Hyprland.dispatch('hl.dsp.focus({ window = "address:' + hex + '" })')
        } else if (p.canRaise) {
            p.raise()
        }
    }

    onPlayerChanged: syncPos()
    onActiveChanged: if (active) syncPos()

    Timer {
        interval: 500
        running: svc.active && svc.isPlaying
        repeat: true
        triggeredOnStart: true
        onTriggered: svc.syncPos()
    }
}

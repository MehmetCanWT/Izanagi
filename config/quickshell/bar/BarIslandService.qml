import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."

Scope {
    id: svc
    property bool gameMode: false
    property int gpuTemp: -1
    property int gpuUtil: -1
    property string refreshText: "144Hz"
    property string activeProfile: "stable"

    readonly property var player: {
        const list = Mpris.players.values
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying && (list[i].trackTitle || "").length > 0) return list[i]
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i] && (list[i].trackTitle || "").length > 0) return list[i]
        }
        return null
    }
    readonly property bool hasMedia: !gameMode && player !== null
    readonly property bool isPlaying: hasMedia && player.isPlaying
    readonly property string trackTitle: player ? (player.trackTitle || "").trim() : ""
    readonly property string trackArtist: player ? (player.trackArtist || "").trim() : ""
    readonly property string trackArtUrl: (player && player.trackArtUrl) ? player.trackArtUrl : ""
    readonly property string plainLabel: trackArtist.length > 0 ? (trackTitle + " · " + trackArtist) : trackTitle
    readonly property string richLabel: trackArtist.length > 0
        ? (escHtml(trackTitle) + "<span style='color:" + Theme.fgDim + ";'> · " + escHtml(trackArtist) + "</span>")
        : escHtml(trackTitle)

    function escHtml(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function focusPlayer() {
        const p = svc.player
        if (!p) return
        const desktop = (p.desktopEntry || "").trim().toLowerCase()
        const ident = (p.identity || "").trim().toLowerCase()
        const title = (p.trackTitle || "").trim().toLowerCase().slice(0, 20)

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
            (title && pick(t => ttlOf(t).includes(title)))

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

    function updateRefreshText() {
        const monitor = Hyprland.focusedMonitor
        const ipc = monitor && monitor.lastIpcObject ? monitor.lastIpcObject : null
        const hz = ipc && Number(ipc.refreshRate) > 0 ? Math.round(Number(ipc.refreshRate)) : 144
        svc.refreshText = hz + "Hz" + (svc.gameMode && svc.activeProfile === "adaptive" ? " VRR" : "")
    }

    FileView {
        path: "/tmp/izanagi-gamemode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            svc.gameMode = text().trim() === "1"
            svc.updateRefreshText()
        }
        onLoadFailed: { svc.gameMode = false; svc.updateRefreshText() }
    }

    FileView {
        path: "/tmp/izanagi-game-profile"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const value = text().trim()
            svc.activeProfile = ["stable", "adaptive", "latency", "hdr"].indexOf(value) >= 0 ? value : "stable"
            svc.updateRefreshText()
        }
    }

    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() { svc.updateRefreshText() }
    }

    Timer {
        interval: 2000
        running: svc.gameMode
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!gpuProc.running) gpuProc.running = true
    }

    Process {
        id: gpuProc
        command: ["timeout", "1", "nvidia-smi", "--query-gpu=temperature.gpu,utilization.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(",")
                if (parts.length >= 2) {
                    const t = parseInt(parts[0].trim(), 10)
                    const u = parseInt(parts[1].trim(), 10)
                    if (!isNaN(t)) svc.gpuTemp = t
                    if (!isNaN(u)) svc.gpuUtil = u
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."
import "../services/MprisUtils.js" as MprisUtils

Scope {
    id: svc
    property bool gameMode: false
    property int gpuTemp: -1
    property int gpuUtil: -1
    property string refreshText: "144Hz"
    property string activeProfile: "stable"

    readonly property var player: MprisUtils.pickActivePlayer(Mpris.players.values)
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

    function focusPlayer() { MprisUtils.focusPlayer(svc.player, Hyprland) }

    function updateRefreshText() {
        const monitor = Hyprland.focusedMonitor
        const ipc = monitor && monitor.lastIpcObject ? monitor.lastIpcObject : null
        const hz = ipc && Number(ipc.refreshRate) > 0 ? Math.round(Number(ipc.refreshRate)) : 144
        svc.refreshText = hz + "Hz" + (svc.gameMode && svc.activeProfile === "adaptive" ? " VRR" : "")
    }

    FileView {
        path: Theme.runtimeDir + "/izanagi-gamemode"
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
        path: Theme.runtimeDir + "/izanagi-game-profile"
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

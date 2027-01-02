import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../../services/MprisUtils.js" as MprisUtils

Scope {
    id: bridge
    required property bool active
    property real posSec: 0

    readonly property var player: MprisUtils.pickActivePlayer(Mpris.players.values)
    readonly property string status: player ? (player.isPlaying ? "Playing" : "Paused") : ""
    readonly property string title: player ? (player.trackTitle || "").trim() : ""
    readonly property string artist: player ? (player.trackArtist || "").trim() : ""
    readonly property string rawArt: (player && player.trackArtUrl) ? String(player.trackArtUrl) : ""
    readonly property string art: /\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(rawArt) ? "" : rawArt
    readonly property string posText: MprisUtils.fmtTime(posSec)
    readonly property string lenText: MprisUtils.fmtTime((player && player.length > 0) ? player.length : 0)

    function syncPos() {
        if (!bridge.player) { bridge.posSec = 0; return }
        try { bridge.player.positionChanged() } catch (e) {}
        bridge.posSec = Math.max(0, Number(bridge.player.position) || 0)
    }

    function mediaCmd(arg) {
        if (!bridge.player) return
        if (arg === "previous" && bridge.player.canGoPrevious) bridge.player.previous()
        else if (arg === "next" && bridge.player.canGoNext) bridge.player.next()
        else if (arg === "play-pause" && bridge.player.canTogglePlaying) bridge.player.togglePlaying()
    }

    onPlayerChanged: syncPos()
    onActiveChanged: if (active) syncPos()

    Timer {
        interval: 1000
        running: bridge.active && bridge.status === "Playing"
        repeat: true
        triggeredOnStart: true
        onTriggered: bridge.syncPos()
    }
}

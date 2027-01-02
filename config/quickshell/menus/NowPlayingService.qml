import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import ".."
import "../services/MprisUtils.js" as MprisUtils

Scope {
    id: svc
    property bool active: false
    property real posSec: 0

    readonly property var player: MprisUtils.pickActivePlayer(Mpris.players.values)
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
        if (!svc.player) { svc.posSec = 0; return }
        try { svc.player.positionChanged() } catch (e) {}
        svc.posSec = Math.max(0, Number(svc.player.position) || 0)
    }

    function fmtTime(sec) { return MprisUtils.fmtTime(sec) }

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

    function focusPlayer() { MprisUtils.focusPlayer(svc.player, Hyprland) }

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

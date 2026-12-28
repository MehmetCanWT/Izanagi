import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: svc
    readonly property var allowedIds: ["sonata", "spotify", "spotify_player", "ncspot", "youtube-music", "youtubemusic", "ytmdesktop", "pear-desktop", "mpd", "elisa", "amberol", "cider", "feishin", "tidal-hifi", "harmonoid", "lollypop", "rhythmbox", "cmus"]
    readonly property string sonataRuntimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    readonly property var player: {
        const list = Mpris.players.values
        let fallback = null
        for (let i = 0; i < list.length; i++) {
            const p = list[i]
            if (!p || !(p.trackTitle || "").length) continue
            const id = ((p.desktopEntry || "") + " " + (p.identity || "") + " " + (p.dbusName || "")).toLowerCase()
            const allowed = allowedIds.some(k => id.indexOf(k) !== -1)
            if (allowed && p.isPlaying) return p
            if (allowed && !fallback) fallback = p
        }
        return fallback
    }

    readonly property string status: player ? (player.isPlaying ? "Playing" : "Paused") : ""
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string artUrl: {
        if (!player) return ""
        const meta = player.metadata || ({})
        const motion = meta["sonata:motionArtUrl"] ? String(meta["sonata:motionArtUrl"]) : ""
        return motion.length > 0 ? motion : (player.trackArtUrl || "")
    }
    readonly property bool isVideo: /\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(artUrl)
    property real posSec: 0
    readonly property real lenSec: (player && player.length > 0) ? player.length : 0

    property var lyricsLines: []
    property int activeLyricIndex: -1

    FileView {
        path: svc.sonataRuntimeDir + "/sonata/lyrics.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (data && Array.isArray(data.lines) && data.lines.length > 0 && (data.state === "Synced" || data.state === "Plain")) {
                    svc.lyricsLines = data.lines
                    if (typeof data.active_index === "number") svc.activeLyricIndex = data.active_index
                } else {
                    svc.lyricsLines = []
                    svc.activeLyricIndex = -1
                }
            } catch (e) {}
        }
    }

    FileView {
        path: svc.sonataRuntimeDir + "/sonata/now_playing.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (data && data.lyrics && typeof data.lyrics.active_index === "number") {
                    svc.activeLyricIndex = data.lyrics.active_index
                }
            } catch (e) {}
        }
    }

    Timer {
        interval: 1000
        running: svc.player !== null && svc.player.isPlaying
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (svc.player) {
                svc.player.positionChanged()
                svc.posSec = Math.max(0, svc.player.position || 0)
            }
        }
    }

    onPlayerChanged: svc.posSec = (svc.player && svc.player.position > 0) ? svc.player.position : 0

    function fmtTime(sec) {
        if (!sec || sec < 0) return "0:00"
        const s = Math.floor(sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return m + ":" + (r < 10 ? "0" + r : r)
    }

    function mediaCmd(arg) {
        if (!svc.player) return
        if (arg === "previous" && svc.player.canGoPrevious) svc.player.previous()
        else if (arg === "next" && svc.player.canGoNext) svc.player.next()
        else if (arg === "play-pause" && svc.player.canTogglePlaying) svc.player.togglePlaying()
    }

    function seekTo(sec) {
        if (!svc.player || !svc.player.canSeek) return
        const target = Math.max(0, Math.floor(sec))
        svc.player.position = target
        svc.posSec = target
    }
}

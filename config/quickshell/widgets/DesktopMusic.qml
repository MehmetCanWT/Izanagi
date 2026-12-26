import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property string status: ""
    property string title: ""
    property string artist: ""
    property string artUrl: ""
    readonly property bool isVideo: /\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(artUrl)
    property real posSec: 0
    property real lenSec: 0

    // Sonata synced lyrics state
    property var lyricsLines: []
    property int activeLyricIndex: -1

    readonly property string sonataRuntimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    FileView {
        id: lyricsFile
        path: root.sonataRuntimeDir + "/sonata/lyrics.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (data && Array.isArray(data.lines) && data.lines.length > 0 && (data.state === "Synced" || data.state === "Plain")) {
                    root.lyricsLines = data.lines
                    if (typeof data.active_index === "number") {
                        root.activeLyricIndex = data.active_index
                    }
                } else {
                    root.lyricsLines = []
                    root.activeLyricIndex = -1
                }
            } catch (e) {
                // Ignore transient write
            }
        }
    }

    FileView {
        id: nowPlayingFile
        path: root.sonataRuntimeDir + "/sonata/now_playing.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (data && data.lyrics && typeof data.lyrics.active_index === "number") {
                    root.activeLyricIndex = data.lyrics.active_index
                }
            } catch (e) {
                // Ignore transient write
            }
        }
    }

    function fmtTime(sec) {
        if (!sec || sec < 0) return "0:00"
        const s = Math.floor(sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return m + ":" + (r < 10 ? "0" + r : r)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: mediaProc.running = true
    }

    readonly property string allowedPlayers: "sonata,spotify,spotify_player,ncspot,youtube-music,YouTubeMusic,ytmdesktop,pear-desktop,mpd,elisa,amberol,cider,feishin,tidal-hifi,harmonoid,lollypop,rhythmbox,cmus"

    function mediaCmd(arg) {
        actProc.command = ["playerctl", "-p", root.allowedPlayers, arg]
        actProc.running = true
    }

    function seekTo(sec) {
        actProc.command = ["playerctl", "-p", root.allowedPlayers, "position", String(Math.max(0, Math.floor(sec)))]
        actProc.running = true
    }

    Process {
        id: mediaProc
        command: [
            "playerctl", "-p", root.allowedPlayers, "metadata", "--format",
            "{{status}}\t{{title}}\t{{artist}}\t{{sonata:motionArtUrl}}\t{{mpris:artUrl}}\t{{position}}\t{{mpris:length}}"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = this.text.trim()
                if (!raw) {
                    root.status = ""
                    root.title = ""
                    root.artist = ""
                    root.artUrl = ""
                    root.posSec = 0
                    root.lenSec = 0
                    return
                }
                const p = raw.split("\t")
                root.status = (p[0] || "").trim()
                root.title = (p[1] || "").trim()
                root.artist = (p[2] || "").trim()
                root.artUrl = ((p[3] || "").trim()) || ((p[4] || "").trim())
                const posUs = parseFloat(p[5] || "0") || 0
                const lenUs = parseFloat(p[6] || "0") || 0
                root.posSec = posUs > 0 ? (posUs / 1000000.0) : 0
                root.lenSec = lenUs > 0 ? (lenUs / 1000000.0) : 0
            }
        }
    }

    Process {
        id: actProc
        onExited: mediaProc.running = true
    }

    PanelWindow {
        visible: root.title.length > 0
        anchors {
            bottom: true
            right: true
        }
        margins {
            bottom: 28
            right: 28
        }
        implicitWidth: 300
        implicitHeight: col.implicitHeight + 16
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        Rectangle {
            anchors.fill: parent
            color: "transparent"

            ColumnLayout {
                id: col
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 6
                }
                spacing: 12

                // Smooth fixed-height 5-line scrolling lyrics above artwork (never shifts layout)
                ListView {
                    id: lyricsList
                    visible: root.lyricsLines.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    clip: true
                    interactive: false
                    model: root.lyricsLines
                    currentIndex: root.activeLyricIndex >= 0 ? root.activeLyricIndex : 0
                    preferredHighlightBegin: height / 2 - 12
                    preferredHighlightEnd: height / 2 + 12
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    highlightMoveDuration: 420
                    spacing: 0

                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property int dist: Math.abs(index - (root.activeLyricIndex >= 0 ? root.activeLyricIndex : 0))
                        readonly property bool isActive: dist === 0

                        width: lyricsList.width
                        height: 24

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: (modelData && modelData.text) ? modelData.text : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: isActive
                            color: isActive ? (Theme.isDarkPalette ? "#ffffff" : Theme.fg) : (Theme.isDarkPalette ? "#d9ffffff" : Theme.fgDim)
                            style: Text.Outline
                            styleColor: Theme.isDarkPalette ? "#bb000000" : "#66ffffff"
                            opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.62 : (dist === 2 ? 0.28 : 0.0))
                            scale: dist === 0 ? 1.06 : (dist === 1 ? 0.95 : 0.88)

                            Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
                            Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
                            Behavior on color { ColorAnimation { duration: 320 } }
                        }
                    }
                }

                // Large Square Cover Art
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 268

                    Item {
                        id: coverVisual
                        anchors.fill: parent

                        Rectangle {
                            anchors.fill: parent
                            color: Theme.surfaceContainer
                            visible: root.artUrl.length === 0
                            Text {
                                anchors.centerIn: parent
                                text: "󰎈"
                                font.family: Theme.fontFamily
                                font.pixelSize: 48
                                color: Theme.accent
                            }
                        }

                        AnimatedImage {
                            id: coverImg
                            anchors.fill: parent
                            source: !root.isVideo ? root.artUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            sourceSize: Qt.size(512, 512)
                            playing: root.status === "Playing"
                            visible: root.artUrl.length > 0 && !root.isVideo
                        }

                        MediaPlayer {
                            id: coverPlayer
                            source: root.isVideo ? root.artUrl : ""
                            loops: MediaPlayer.Infinite
                            audioOutput: AudioOutput { muted: true }
                            videoOutput: coverVideo
                            Component.onCompleted: if (root.isVideo && root.status === "Playing") play()
                            onSourceChanged: {
                                if (root.isVideo && root.status === "Playing") play()
                                else if (!root.isVideo || !root.artUrl) stop()
                            }
                        }

                        Connections {
                            target: root
                            function onStatusChanged() {
                                if (!root.isVideo) return
                                if (root.status === "Playing") coverPlayer.play()
                                else coverPlayer.pause()
                            }
                        }

                        VideoOutput {
                            id: coverVideo
                            anchors.fill: parent
                            fillMode: VideoOutput.PreserveAspectCrop
                            visible: root.artUrl.length > 0 && root.isVideo
                        }
                    }

                    Rectangle {
                        id: coverMask
                        anchors.fill: parent
                        radius: 14
                        visible: false
                        layer.enabled: true
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: coverVisual
                        maskEnabled: true
                        maskSource: coverMask
                    }
                }

                // Track Info
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.title
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.isDarkPalette ? "#ffffff" : Theme.fg
                        style: Text.Outline
                        styleColor: Theme.isDarkPalette ? "#aa000000" : "#66ffffff"
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: root.artist.length > 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.artist
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fgDim
                        style: Text.Outline
                        styleColor: Theme.isDarkPalette ? "#aa000000" : "#66ffffff"
                        elide: Text.ElideRight
                    }
                }

                // Timestamp + Seekable Progress Bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.glassTrackBg

                            Rectangle {
                                readonly property real ratio: root.lenSec > 0 ? Math.min(1, Math.max(0, root.posSec / root.lenSec)) : 0
                                width: parent.width * ratio
                                height: parent.height
                                radius: 3
                                color: Theme.glassPrimaryHi
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: (mouse) => {
                                if (root.lenSec > 0) root.seekTo((mouse.x / width) * root.lenSec)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.fmtTime(root.posSec)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.fgDim
                            Layout.fillWidth: true
                        }
                        Text {
                            text: root.fmtTime(root.lenSec)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.fgDim
                        }
                    }
                }

                // Media Controls
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 18

                    Rectangle {
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                        color: Theme.glassElevated
                        border.width: 1; border.color: Theme.glassRim
                        Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.mediaCmd("previous") }
                    }
                    Rectangle {
                        Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: 21
                        color: Theme.primary
                        Text {
                            anchors.centerIn: parent
                            text: root.status === "Playing" ? "󰏤" : "󰐊"
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            color: Theme.fgOnPrimary
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.mediaCmd("play-pause") }
                    }
                    Rectangle {
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                        color: Theme.glassElevated
                        border.width: 1; border.color: Theme.glassRim
                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.mediaCmd("next") }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets
import ".."

// Dynamic center island: Native MPRIS media (click to focus app) | Game HUD telemetry
Rectangle {
    id: island
    property bool gameMode: false
    property int gpuTemp: -1
    property int gpuUtil: -1
    property string refreshText: "144Hz VRR"
    signal openSystem()

    // Select active playing MPRIS player, else first player with track info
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
    readonly property string plainLabel: trackArtist.length > 0 ? (trackTitle + " · " + trackArtist) : trackTitle
    readonly property string richLabel: trackArtist.length > 0
        ? (escHtml(trackTitle) + "<span style='color:" + Theme.fgDim + ";'> · " + escHtml(trackArtist) + "</span>")
        : escHtml(trackTitle)

    function escHtml(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function focusPlayer() {
        const p = island.player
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

    // Watch zero-fork state file updated by hypr/configs/gamemode.lua
    FileView {
        id: gmFile
        path: "/tmp/izanagi-gamemode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: island.gameMode = text().trim() === "1"
        onLoadFailed: island.gameMode = false
    }

    // Poll GPU telemetry ONLY while Game Mode is active
    Timer {
        interval: 2000
        running: island.gameMode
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
                    if (!isNaN(t)) island.gpuTemp = t
                    if (!isNaN(u)) island.gpuUtil = u
                }
            }
        }
    }

    TextMetrics {
        id: mediaMetrics
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: island.plainLabel
    }

    readonly property int mediaTargetWidth: Math.min(340, Math.max(120, Math.ceil(5 + 22 + 8 + mediaMetrics.advanceWidth + 10 + 10 + 12)))
    readonly property int gameTargetWidth: Math.min(360, Math.max(140, Math.ceil(gameRow.implicitWidth + 24)))

    visible: gameMode || hasMedia
    implicitHeight: 30
    implicitWidth: gameMode ? gameTargetWidth : mediaTargetWidth
    radius: 15
    color: gameMode
        ? (Theme.isDarkPalette ? Qt.rgba(0.06, 0.14, 0.10, 0.96) : Qt.rgba(0.86, 0.98, 0.91, 0.96))
        : (pillHover.hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
    border.width: 1
    border.color: gameMode ? Theme.gameAccent : (pillHover.hovered ? Theme.primary : Theme.outlineVariant)
    clip: true

    Behavior on implicitWidth {
        NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring }
    }
    Behavior on border.color { ColorAnimation { duration: 160 } }
    Behavior on color { ColorAnimation { duration: 140 } }

    HoverHandler {
        id: pillHover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (island.gameMode) island.openSystem()
            else if (island.hasMedia) island.focusPlayer()
        }
    }

    // State 1: Native MPRIS Media Pill (cover + elided title · artist + waveform)
    RowLayout {
        visible: island.hasMedia
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 4
            rightMargin: 11
        }
        spacing: 8

        ClippingRectangle {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            radius: 11
            color: Theme.surfaceContainerHigh

            Text {
                anchors.centerIn: parent
                visible: coverImg.status !== Image.Ready
                text: "󰝚"
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.primary
            }

            Image {
                id: coverImg
                anchors.fill: parent
                source: (island.player && island.player.trackArtUrl) ? island.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(44, 44)
                asynchronous: true
                cache: true
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            textFormat: Text.StyledText
            text: island.richLabel
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: Theme.fg
            maximumLineCount: 1
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        // Compact live waveform bars anchored bottom inside fixed box
        Item {
            Layout.preferredWidth: 10
            Layout.preferredHeight: 12
            Layout.alignment: Qt.AlignVCenter

            RowLayout {
                anchors.fill: parent
                spacing: 2

                Repeater {
                    model: 3
                    delegate: Rectangle {
                        id: barRect
                        required property int index
                        readonly property real idleH: index === 1 ? 8 : (index === 2 ? 5 : 4)
                        Layout.alignment: Qt.AlignBottom
                        Layout.preferredWidth: 2
                        Layout.preferredHeight: idleH
                        radius: 1
                        color: island.isPlaying ? Theme.primary : Theme.fgDim

                        SequentialAnimation on Layout.preferredHeight {
                            running: island.isPlaying
                            loops: Animation.Infinite
                            NumberAnimation { to: 3 + (barRect.index % 2); duration: 280 + barRect.index * 90; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 11 - (barRect.index % 2) * 2; duration: 280 + barRect.index * 90; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
        }
    }

    // State 2: Game HUD Pill
    RowLayout {
        id: gameRow
        visible: island.gameMode
        anchors.centerIn: parent
        spacing: 7
        Rectangle { Layout.preferredWidth: 6; Layout.preferredHeight: 6; radius: 3; color: Theme.gameAccent }
        Text {
            text: "GAME"
            font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.gameAccent
        }
        Text { text: "|"; font.pixelSize: 11; color: Qt.rgba(1, 1, 1, 0.28) }
        Text {
            text: island.refreshText
            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg
        }
        Text {
            visible: island.gpuTemp >= 0
            text: "|"
            font.pixelSize: 11; color: Qt.rgba(1, 1, 1, 0.28)
        }
        Text {
            visible: island.gpuTemp >= 0
            text: island.gpuTemp + "°C" + (island.gpuUtil >= 0 ? " " + island.gpuUtil + "%" : "")
            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.primary
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets
import ".."

// Dynamic center island: Idle clock | Native MPRIS media | Game HUD telemetry
Rectangle {
    id: island
    property bool gameMode: false
    property string clockText: ""
    property int gpuTemp: -1
    property int gpuUtil: -1
    property string refreshText: "144Hz VRR"
    signal openCalendar()
    signal openMedia()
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
                    island.gpuTemp = isNaN(t) ? -1 : t
                    island.gpuUtil = isNaN(u) ? -1 : u
                }
            }
        }
    }

    implicitHeight: 28
    implicitWidth: Math.min(540, Math.max(136, contentRow.implicitWidth + 30))
    radius: 14
    color: gameMode ? Qt.rgba(0.04, 0.10, 0.08, 0.88) : Theme.glassElevated
    border.width: 1
    border.color: gameMode ? Qt.rgba(0.43, 0.91, 0.72, 0.56) : (hasMedia ? Theme.glassRimAccent : Theme.glassRim)
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: island.gameMode ? Qt.rgba(0.43, 0.91, 0.72, 0.15) : Theme.glassSheenTop }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: island.gameMode ? Qt.rgba(0.02, 0.06, 0.05, 0.08) : Theme.glassSheenBot }
        }
    }

    Behavior on implicitWidth {
        NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring }
    }
    Behavior on border.color { ColorAnimation { duration: 180 } }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 8

        // State 1: Idle Clock
        Text {
            visible: !island.gameMode && !island.hasMedia
            text: island.clockText
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: Theme.fg
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: island.openCalendar()
            }
        }

        // State 2: Native MPRIS Media Island
        RowLayout {
            visible: island.hasMedia
            spacing: 10

            ClippingRectangle {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                radius: 6
                color: Theme.surfaceContainerHigh
                visible: island.player && (island.player.trackArtUrl || "").length > 0
                Image {
                    anchors.fill: parent
                    source: (island.player && island.player.trackArtUrl) ? island.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(28, 28)
                    asynchronous: true
                    cache: true
                }
            }

            RowLayout {
                spacing: 6
                Layout.maximumWidth: 280
                Text {
                    text: island.player ? (island.player.trackTitle || "") : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.maximumWidth: 185
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: island.openMedia()
                    }
                }
                Text {
                    visible: island.player && (island.player.trackArtist || "").length > 0
                    text: island.player ? ("· " + (island.player.trackArtist || "")) : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.fgDim
                    elide: Text.ElideRight
                    Layout.maximumWidth: 110
                }
            }

            // Compact live waveform bars (only animates while playing)
            Row {
                spacing: 2
                Layout.alignment: Qt.AlignVCenter
                Repeater {
                    model: [0.35, 0.72, 0.48]
                    delegate: Rectangle {
                        required property real modelData
                        required property int index
                        width: 2
                        height: 11
                        radius: 1
                        color: Theme.glassPrimaryHi
                        transformOrigin: Item.Bottom
                        scale: island.isPlaying ? 1.0 : modelData
                        SequentialAnimation on height {
                            running: island.isPlaying
                            loops: Animation.Infinite
                            NumberAnimation { to: 4 + (index % 2) * 2; duration: 280 + index * 95; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 11 - (index % 2); duration: 280 + index * 95; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }

            Row {
                spacing: 3
                Text {
                    text: "󰒮"
                    font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (island.player && island.player.canGoPrevious) island.player.previous() }
                }
                Text {
                    text: island.isPlaying ? "󰏤" : "󰐊"
                    font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.primary
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (island.player && island.player.canTogglePlaying) island.player.togglePlaying() }
                }
                Text {
                    text: "󰒭"
                    font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (island.player && island.player.canGoNext) island.player.next() }
                }
            }
        }

        // State 3: Game HUD Pill
        Item {
            visible: island.gameMode
            implicitWidth: gameRow.implicitWidth
            implicitHeight: gameRow.implicitHeight
            RowLayout {
                id: gameRow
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
                    font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.glassPrimaryHi
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: island.openSystem()
            }
        }
    }
}

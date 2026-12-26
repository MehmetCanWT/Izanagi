import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool open: false
    property string kind: "bar" // "bar" | "color"
    property string icon: "󰕾"
    property string label: "Volume"
    property int value: 0
    property bool muted: false
    property string swatchHex: ""

    IpcHandler {
        target: "osd"
        function showVolume(): void { volProc.running = true }
        function showMic(): void { micProc.running = true }
        function showBrightness(): void { brightProc.running = true }
        function showColor(hex: string): void {
            const clean = String(hex || "").trim()
            if (!clean) return
            root.kind = "color"
            root.swatchHex = clean
            root.label = clean.toUpperCase()
            root.open = true
            hideTimer.restart()
        }
    }

    function trigger(ic, lbl, val, isMuted) {
        root.kind = "bar"
        root.icon = ic
        root.label = lbl
        root.value = Math.max(0, Math.min(100, val))
        root.muted = isMuted
        root.open = true
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.open = false
    }

    Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = this.text.trim()
                const muted = s.indexOf("[MUTED]") !== -1
                const m = s.match(/Volume:\s*([0-9.]+)/)
                const pct = m ? Math.round(parseFloat(m[1]) * 100) : 0
                root.trigger(muted ? "󰖁" : "󰕾", "Volume", pct, muted)
            }
        }
    }

    Process {
        id: micProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = this.text.trim()
                const muted = s.indexOf("[MUTED]") !== -1
                const m = s.match(/Volume:\s*([0-9.]+)/)
                const pct = m ? Math.round(parseFloat(m[1]) * 100) : 0
                root.trigger(muted ? "󰍭" : "󰍬", "Microphone", pct, muted)
            }
        }
    }

    Process {
        id: brightProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const b = parseInt(this.text.trim(), 10)
                if (!isNaN(b)) root.trigger("󰃠", "Brightness", b, false)
            }
        }
    }

    PanelWindow {
        visible: root.open || osdCard.opacity > 0.01
        anchors { bottom: true }
        margins { bottom: 78 }
        implicitWidth: 268
        implicitHeight: 56
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        RectangularShadow {
            anchors.fill: osdCard
            radius: osdCard.radius
            blur: 18
            spread: 1
            offset: Qt.vector2d(0, 4)
            color: Qt.rgba(0, 0, 0, (Theme.isDarkPalette ? 0.48 : 0.20) * osdCard.opacity)
            transform: Translate { y: osdSlide.y }
        }

        Rectangle {
            id: osdCard
            anchors.fill: parent
            radius: 14
            color: Theme.ccPanelBg
            border.width: 1
            border.color: root.muted ? Theme.error : Theme.outlineVariant
            opacity: root.open ? 1.0 : 0.0
            transform: Translate {
                id: osdSlide
                y: root.open ? 0 : 10
                Behavior on y { NumberAnimation { duration: 170; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring } }
            }
            Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            // Color picker toast
            RowLayout {
                visible: root.kind === "color"
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 12
                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 9
                    color: root.swatchHex || "transparent"
                    border.width: 1
                    border.color: Theme.outlineVariant
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: root.label; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg }
                    Text { text: "Copied to clipboard"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                }
            }

            // Volume / Mic / Brightness bar
            RowLayout {
                visible: root.kind === "bar"
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 12

                Text {
                    text: root.icon
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    color: root.muted ? Theme.error : Theme.primary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.fgDim
                            Layout.fillWidth: true
                        }
                        Text {
                            text: root.muted ? "Muted" : (root.value + "%")
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.fg
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        radius: 3
                        color: Theme.glassTrackBg

                        Rectangle {
                            width: Math.max(0, Math.min(parent.width, parent.width * (root.value / 100)))
                            height: parent.height
                            radius: 3
                            color: root.muted ? Theme.error : Theme.primary
                            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }
    }
}

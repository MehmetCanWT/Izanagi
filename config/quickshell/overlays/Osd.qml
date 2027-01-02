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

    Timer { id: hideTimer; interval: 1500; onTriggered: root.open = false }

    Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = this.text.trim()
                const muted = s.indexOf("[MUTED]") !== -1
                const m = s.match(/Volume:\s*([0-9.]+)/)
                root.trigger(muted ? "󰖁" : "󰕾", "Volume", m ? Math.round(parseFloat(m[1]) * 100) : 0, muted)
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
                root.trigger(muted ? "󰍭" : "󰍬", "Microphone", m ? Math.round(parseFloat(m[1]) * 100) : 0, muted)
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
        implicitWidth: 276
        implicitHeight: Math.max(60, (root.kind === "color" ? colorRow.implicitHeight : barRow.implicitHeight) + Theme.padMd * 2)
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        RectangularShadow {
            anchors.fill: osdCard
            radius: osdCard.radius
            blur: 18
            spread: 1
            offset: Qt.vector2d(0, 4)
            color: Qt.rgba(Theme.shadowColor.r, Theme.shadowColor.g, Theme.shadowColor.b, Theme.shadowColor.a * osdCard.opacity)
            transform: Translate { y: osdSlide.y }
        }

        Rectangle {
            id: osdCard
            anchors.fill: parent
            radius: Theme.radiusMd + 2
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

            RowLayout {
                id: colorRow
                visible: root.kind === "color"
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Theme.padLg - 2; rightMargin: Theme.padLg - 2 }
                spacing: Theme.spaceMd

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    Layout.alignment: Qt.AlignVCenter
                    radius: Theme.radiusSm + 1
                    color: root.swatchHex || "transparent"
                    border.width: 1
                    border.color: Theme.outlineVariant
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Text { text: root.label; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: "Copied to clipboard"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fgDim; elide: Text.ElideRight; Layout.fillWidth: true }
                }
            }

            RowLayout {
                id: barRow
                visible: root.kind === "bar"
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Theme.padLg - 2; rightMargin: Theme.padLg - 2 }
                spacing: Theme.spaceMd

                Text {
                    text: root.icon
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    color: root.muted ? Theme.error : Theme.primary
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: root.label; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fgDim; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: root.muted ? "Muted" : (root.value + "%"); font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.bold: true; color: Theme.fg }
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

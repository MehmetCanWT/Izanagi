import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property real anchorX: -1
    property int volPct: 50
    property bool volMuted: false
    property int micPct: 50
    property bool micMuted: false
    property var sinks: []
    property int pendingVol: -1
    property int pendingMic: -1
    signal changed()

    function toggleMenu(): void {
        if (!root.open) {
            root.refresh()
            root.open = true
        } else {
            root.open = false
        }
    }

    function closeMenu(): bool {
        if (root.open) {
            root.open = false
            return true
        }
        return false
    }

    IpcHandler {
        target: "audio"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    Timer {
        id: volApplyTimer
        interval: 35
        repeat: false
        onTriggered: {
            if (root.pendingVol >= 0) {
                const val = root.pendingVol
                root.pendingVol = -1
                Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", val + "%"])
                root.changed()
            }
        }
    }

    Timer {
        id: micApplyTimer
        interval: 35
        repeat: false
        onTriggered: {
            if (root.pendingMic >= 0) {
                const val = root.pendingMic
                root.pendingMic = -1
                Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", val + "%"])
                root.changed()
            }
        }
    }

    function refresh() { infoProc.running = true }

    function setVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        root.volPct = clamped
        root.pendingVol = clamped
        if (!volApplyTimer.running) volApplyTimer.start()
    }

    function setMicVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        root.micPct = clamped
        root.pendingMic = clamped
        if (!micApplyTimer.running) micApplyTimer.start()
    }

    function toggleMute() {
        actionProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        actionProc.running = true
    }

    function toggleMicMute() {
        actionProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
        actionProc.running = true
    }

    function setDefaultSink(id) {
        actionProc.command = ["wpctl", "set-default", String(id)]
        actionProc.running = true
    }

    Process {
        id: infoProc
        command: [
            "sh", "-c",
            "sink=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "src=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null); " +
            "printf 'SINK:%s\\nSRC:%s\\n' \"$sink\" \"$src\"; " +
            "wpctl status 2>/dev/null | awk '/├─ Sinks:/,/├─ Sources:/{ if ($0 ~ /[0-9]+\\./) print \"DEV:\" $0 }'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const sinkList = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (line.startsWith("SINK:")) {
                        const s = line.slice(5)
                        root.volMuted = s.indexOf("[MUTED]") !== -1
                        const m = s.match(/Volume:\s*([0-9.]+)/)
                        if (m && !volSlider.dragging && !volApplyTimer.running) root.volPct = Math.round(parseFloat(m[1]) * 100)
                    } else if (line.startsWith("SRC:")) {
                        const s = line.slice(4)
                        root.micMuted = s.indexOf("[MUTED]") !== -1
                        const m = s.match(/Volume:\s*([0-9.]+)/)
                        if (m && !micSlider.dragging && !micApplyTimer.running) root.micPct = Math.round(parseFloat(m[1]) * 100)
                    } else if (line.startsWith("DEV:")) {
                        const raw = line.slice(4)
                        const active = raw.indexOf("*") !== -1
                        const m = raw.match(/(\d+)\.\s*(.+?)(\s*\[vol:.*\])?$/)
                        if (m) sinkList.push({ id: m[1], name: m[2].trim(), active })
                    }
                }
                root.sinks = sinkList
            }
        }
    }

    Process {
        id: actionProc
        onExited: {
            root.refresh()
            root.changed()
        }
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 356
        spacing: 10
        onCloseRequested: root.open = false

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: (root.volMuted ? "󰖁  " : "󰕾  ") + "Volume  " + root.volPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.bold: true
                color: "#ffffff"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }

            TogglePill {
                pillWidth: 56
                active: !root.volMuted
                activeText: "LIVE"
                inactiveText: "MUTED"
                inactiveColor: Theme.error
                inactiveTextColor: Theme.fgOnPrimary
                onToggled: root.toggleMute()
            }
        }

        SliderBar {
            id: volSlider
            value: root.volPct
            fillColor: root.volMuted ? Theme.error : Theme.accent
            onMoved: (val) => root.setVolume(val)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: (root.micMuted ? "󰍭  " : "󰍬  ") + "Mic  " + root.micPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
                color: "#ffffff"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }

            TogglePill {
                pillWidth: 56
                pillHeight: 22
                active: root.micMuted
                activeText: "MUTED"
                inactiveText: "ON"
                activeColor: Theme.error
                onToggled: root.toggleMicMute()
            }
        }

        SliderBar {
            id: micSlider
            value: root.micPct
            fillColor: root.micMuted ? Theme.error : Theme.tertiary
            onMoved: (val) => root.setMicVolume(val)
        }

        ColumnLayout {
            visible: root.sinks.length > 0
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.outlineVariant
                opacity: 0.55
            }

            Text {
                text: "Output Devices"
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textDim
            }

            Repeater {
                model: root.sinks
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 34
                    radius: 8
                    color: modelData.active ? Theme.primaryContainer : Theme.surfaceContainer
                    border.width: modelData.active ? 1 : 0
                    border.color: Theme.accent

                    Text {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.name
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: modelData.active
                        color: "#ffffff"
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.setDefaultSink(modelData.id)
                    }
                }
            }
        }
    }
}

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
    property int brightPct: 100
    property bool nightLightOn: false
    property int nightTemp: 4000
    property bool hasHyprsunset: false
    property int pendingBright: -1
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
        target: "brightness"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    Timer {
        id: brightApplyTimer
        interval: 35
        repeat: false
        onTriggered: {
            if (root.pendingBright >= 1) {
                const val = root.pendingBright
                root.pendingBright = -1
                Quickshell.execDetached(["brightnessctl", "-q", "set", val + "%"])
                root.changed()
            }
        }
    }

    function refresh() { infoProc.running = true }

    function setBrightness(pct) {
        const clamped = Math.max(1, Math.min(100, Math.round(pct)))
        root.brightPct = clamped
        root.pendingBright = clamped
        if (!brightApplyTimer.running) brightApplyTimer.start()
    }

    function setNightLight(enable, temp) {
        const t = temp || root.nightTemp
        root.nightTemp = t
        if (enable) {
            root.nightLightOn = true
            Quickshell.execDetached(["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true; hyprsunset -t " + t + " >/dev/null 2>&1 &"])
        } else {
            root.nightLightOn = false
            Quickshell.execDetached(["pkill", "-x", "hyprsunset"])
        }
    }

    Process {
        id: infoProc
        command: ["sh", "-c", "br=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'); nl=$(pgrep -x hyprsunset >/dev/null && echo 1 || echo 0); hs=$(command -v hyprsunset >/dev/null && echo 1 || echo 0); printf '%s\\n%s\\n%s\\n' \"$br\" \"$nl\" \"$hs\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const b = parseInt((lines[0] || "").trim(), 10)
                if (!isNaN(b) && !brightSlider.dragging && !brightApplyTimer.running) root.brightPct = b
                root.nightLightOn = (lines[1] || "").trim() === "1"
                root.hasHyprsunset = (lines[2] || "").trim() === "1"
            }
        }
    }

    Process {
        id: actionProc
        onExited: root.changed()
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 320
        spacing: 12
        onCloseRequested: root.open = false

        Text {
            text: "󰃠  Brightness  " + root.brightPct + "%"
            font.family: Theme.fontFamily
            font.pixelSize: 14
            font.bold: true
            color: "#ffffff"
        }

        SliderBar {
            id: brightSlider
            value: root.brightPct
            onMoved: (val) => root.setBrightness(val)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [25, 50, 75, 100]
                delegate: Rectangle {
                    required property int modelData
                    Layout.fillWidth: true
                    height: 28
                    radius: 8
                    color: Math.abs(root.brightPct - modelData) <= 3 ? Theme.primaryContainer : Theme.surfaceContainer
                    border.width: Math.abs(root.brightPct - modelData) <= 3 ? 1 : 0
                    border.color: Theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: modelData + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: "#ffffff"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.setBrightness(modelData)
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.border
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.hasHyprsunset ? ("󰖔  Night Light  " + (root.nightLightOn ? (root.nightTemp + "K") : "Off")) : "󰖔  Night Light (install hyprsunset)"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
                color: root.hasHyprsunset ? "#ffffff" : Theme.textDim
            }

            TogglePill {
                visible: root.hasHyprsunset
                active: root.nightLightOn
                onToggled: root.setNightLight(!root.nightLightOn, root.nightTemp)
            }
        }

        RowLayout {
            visible: root.hasHyprsunset
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [3000, 4000, 5000]
                delegate: Rectangle {
                    required property int modelData
                    Layout.fillWidth: true
                    height: 26
                    radius: 8
                    color: (root.nightLightOn && root.nightTemp === modelData) ? Theme.primaryContainer : Theme.surfaceContainer
                    border.width: (root.nightLightOn && root.nightTemp === modelData) ? 1 : 0
                    border.color: Theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: modelData + "K"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: "#ffffff"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.setNightLight(true, modelData)
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

ColumnLayout {
    id: tab
    required property var cc
    spacing: 10

    property var monitors: []

    function applyMonitorCmd(cmd) {
        monActProc.command = ["hyprctl", "eval", cmd]
        monActProc.running = true
    }

    function setLayout(mode) {
        if (tab.monitors.length < 2) return
        const intMon = tab.monitors.find(m => (m.name || "").startsWith("eDP")) || tab.monitors[0]
        const extMon = tab.monitors.find(m => m.name !== intMon.name) || tab.monitors[1]
        if (mode === "extend") {
            tab.applyMonitorCmd("hl.monitor({ output = '" + intMon.name + "', mode = 'preferred', position = '0x0', scale = 1 }); hl.monitor({ output = '" + extMon.name + "', mode = 'preferred', position = 'auto-right', scale = 1 })")
        } else if (mode === "mirror") {
            tab.applyMonitorCmd("hl.monitor({ output = '" + intMon.name + "', mode = 'preferred', position = '0x0', scale = 1 }); hl.monitor({ output = '" + extMon.name + "', mode = 'preferred', position = '0x0', scale = 1, mirror = '" + intMon.name + "' })")
        } else if (mode === "internal") {
            tab.applyMonitorCmd("hl.monitor({ output = '" + intMon.name + "', mode = 'preferred', position = '0x0', scale = 1 }); hl.monitor({ output = '" + extMon.name + "', disabled = true })")
        } else if (mode === "external") {
            tab.applyMonitorCmd("hl.monitor({ output = '" + extMon.name + "', mode = 'preferred', position = '0x0', scale = 1 }); hl.monitor({ output = '" + intMon.name + "', disabled = true })")
        }
    }

    Process {
        id: monProc
        command: ["hyprctl", "monitors", "all", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text)
                    tab.monitors = Array.isArray(arr) ? arr : []
                } catch (e) { tab.monitors = [] }
            }
        }
    }

    Timer {
        id: nlDebounce
        interval: 60
        repeat: false
        property int pendingTemp: 4500
        onTriggered: tab.cc.setNightLight(true, pendingTemp)
    }

    Process {
        id: monActProc
        onExited: monRefresh.restart()
    }
    Timer { id: monRefresh; interval: 350; onTriggered: monProc.running = true }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 84
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text { text: "󰖨  Brightness"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                Text { text: cc.brightPct + "%"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
            }
            SliderBar {
                minValue: 1
                maxValue: 100
                value: cc.brightPct
                fillColor: Theme.primary
                onMoved: (v) => cc.setBrightness(v)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 138
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text { text: "󰖔  Blue Light Filter"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                Text { text: cc.nightLightOn ? cc.nightTemp + "K" : "Off · " + cc.nightTemp + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: cc.nightLightOn ? Theme.primary : Theme.fgDim }
                TogglePill { active: cc.nightLightOn; onToggled: cc.setNightLight(!cc.nightLightOn, cc.nightTemp) }
            }
            SliderBar {
                minValue: 2000
                maxValue: 6500
                value: cc.nightTemp
                fillColor: Theme.tertiary
                onMoved: (v) => {
                    const t = Math.max(2000, Math.min(6500, Math.round(v / 50) * 50))
                    cc.nightTemp = t
                    cc.nightLightOn = true
                    cc.guardKey("nl", 1500)
                    nlDebounce.pendingTemp = t
                    nlDebounce.restart()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [2700, 3500, 4500, 5500]
                    delegate: Rectangle {
                        required property int modelData
                        readonly property bool sel: cc.nightLightOn && Math.abs(cc.nightTemp - modelData) <= 50
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 8
                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: sel ? Theme.ccActiveBorder : Theme.ccCardBorder
                        Text { anchors.centerIn: parent; text: modelData + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: sel ? Theme.fgOnPrimary : Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.setNightLight(true, modelData) }
                    }
                }
            }
        }
    }

    // Connected monitors & multi-monitor quick layout switcher
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: monCol.implicitHeight + 24
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            id: monCol
            anchors { fill: parent; margins: 12 }
            spacing: 8

            Text {
                text: "󰍹  Monitors (" + tab.monitors.length + ")"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.bold: true
                color: Theme.fg
            }

            Repeater {
                model: tab.monitors
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text {
                        text: (modelData.name || "?") + (modelData.disabled ? " (off)" : "")
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: modelData.disabled ? Theme.fgDim : Theme.primary
                        Layout.fillWidth: true
                    }
                    Text {
                        text: (modelData.width || 0) + "×" + (modelData.height || 0) + " @ " + Math.round(modelData.refreshRate || 0) + "Hz"
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim
                    }
                }
            }

            RowLayout {
                visible: tab.monitors.length >= 2
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { id: "extend", label: "Extend" },
                        { id: "mirror", label: "Mirror" },
                        { id: "internal", label: "Internal" },
                        { id: "external", label: "External" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 8
                        color: Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: Theme.ccCardBorder
                        Text { anchors.centerIn: parent; text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tab.setLayout(modelData.id) }
                    }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}

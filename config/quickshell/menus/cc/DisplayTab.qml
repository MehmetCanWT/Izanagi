import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

ColumnLayout {
    id: tab
    required property var cc
    spacing: Theme.spaceMd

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

    SurfaceCard {
        padH: Theme.padMd + 2
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            Text {
                text: "󰖨  Brightness"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
            Text {
                text: tab.cc.brightPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                color: Theme.fgDim
            }
        }

        SliderBar {
            minValue: 1
            maxValue: 100
            value: tab.cc.brightPct
            fillColor: Theme.primary
            onDraggingChanged: tab.cc.sliderDragging = dragging
            onMoved: (v) => tab.cc.setBrightness(v, false)
            onCommitted: (v) => tab.cc.setBrightness(v, true)
        }
    }

    SurfaceCard {
        padH: Theme.padMd + 2
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm + 2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            Text {
                text: "󰖔  Blue Light Filter"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
            Text {
                text: tab.cc.nightLightOn ? tab.cc.nightTemp + "K" : "Off · " + tab.cc.nightTemp + "K"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: tab.cc.nightLightOn ? Theme.primary : Theme.fgDim
            }
            TogglePill {
                active: tab.cc.nightLightOn
                onToggled: tab.cc.setNightLight(!tab.cc.nightLightOn, tab.cc.nightTemp)
            }
        }

        SliderBar {
            minValue: 2000
            maxValue: 6500
            value: tab.cc.nightTemp
            fillColor: Theme.tertiary
            onDraggingChanged: tab.cc.sliderDragging = dragging
            onMoved: (v) => {
                const t = Math.max(2000, Math.min(6500, Math.round(v / 50) * 50))
                tab.cc.nightTemp = t
                tab.cc.nightLightOn = true
                tab.cc.guardKey("nl", 1500)
                nlDebounce.pendingTemp = t
                nlDebounce.restart()
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: width < 280 ? 2 : 4
            rowSpacing: Theme.spaceSm - 2
            columnSpacing: Theme.spaceSm - 2

            Repeater {
                model: [2700, 3500, 4500, 5500]
                delegate: PillButton {
                    required property int modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: modelData + "K"
                    active: tab.cc.nightLightOn && Math.abs(tab.cc.nightTemp - modelData) <= 50
                    onClicked: tab.cc.setNightLight(true, modelData)
                }
            }
        }
    }

    SurfaceCard {
        padH: Theme.padMd + 2
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        Text {
            text: "󰍹  Monitors (" + tab.monitors.length + ")"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.bold: true
            color: Theme.fg
            Layout.fillWidth: true
        }

        Repeater {
            model: tab.monitors
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.spaceSm
                Text {
                    text: (modelData.name || "?") + (modelData.disabled ? " (off)" : "")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: modelData.disabled ? Theme.fgDim : Theme.primary
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
                Text {
                    text: (modelData.width || 0) + "×" + (modelData.height || 0) + " @ " + Math.round(modelData.refreshRate || 0) + "Hz"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: Theme.fgDim
                }
            }
        }

        GridLayout {
            visible: tab.monitors.length >= 2
            Layout.fillWidth: true
            columns: width < 300 ? 2 : 4
            rowSpacing: Theme.spaceSm - 2
            columnSpacing: Theme.spaceSm - 2

            Repeater {
                model: [
                    { id: "extend", label: "Extend" },
                    { id: "mirror", label: "Mirror" },
                    { id: "internal", label: "Internal" },
                    { id: "external", label: "External" }
                ]
                delegate: PillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: modelData.label
                    onClicked: tab.setLayout(modelData.id)
                }
            }
        }
    }
}

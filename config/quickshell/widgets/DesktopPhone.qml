import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property string deviceName: ""
    property bool reachable: false
    property int charge: -1
    property bool charging: false
    property bool vmonOn: false

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!phoneProc.running) phoneProc.running = true
        }
    }

    Process {
        id: phoneProc
        command: [
            "sh", "-c",
            "id=$(kdeconnect-cli -l --id-only 2>/dev/null | head -n1); " +
            "vm=$(\"$HOME/.local/bin/virtual-monitor\" status 2>/dev/null || echo off); " +
            "if [ -z \"$id\" ]; then printf '\\nfalse\\n-1\\nfalse\\n%s\\n' \"$vm\"; exit 0; fi; " +
            "name=$(qdbus6 org.kde.kdeconnect \"/modules/kdeconnect/devices/$id\" org.kde.kdeconnect.device.name 2>/dev/null || true); " +
            "reach=$(qdbus6 org.kde.kdeconnect \"/modules/kdeconnect/devices/$id\" org.kde.kdeconnect.device.isReachable 2>/dev/null || echo false); " +
            "chg=$(qdbus6 org.kde.kdeconnect \"/modules/kdeconnect/devices/$id/battery\" org.kde.kdeconnect.device.battery.charge 2>/dev/null || echo -1); " +
            "is_c=$(qdbus6 org.kde.kdeconnect \"/modules/kdeconnect/devices/$id/battery\" org.kde.kdeconnect.device.battery.isCharging 2>/dev/null || echo false); " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n' \"$name\" \"$reach\" \"$chg\" \"$is_c\" \"$vm\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                root.deviceName = (lines[0] || "").trim()
                root.reachable = (lines[1] || "").trim() === "true"
                const c = parseInt((lines[2] || "-1").trim(), 10)
                root.charge = isNaN(c) ? -1 : c
                root.charging = (lines[3] || "").trim() === "true"
                root.vmonOn = (lines[4] || "").trim() === "on"
            }
        }
    }

    PanelWindow {
        visible: root.deviceName.length > 0 || root.vmonOn
        anchors {
            bottom: true
            left: true
        }
        margins {
            bottom: 168
            left: 28
        }
        implicitWidth: 250
        implicitHeight: col.implicitHeight + 12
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
                spacing: 4

                RowLayout {
                    visible: root.deviceName.length > 0
                    Layout.fillWidth: true
                    Text {
                        text: (root.charging ? "󰂄  " : "  ") + root.deviceName
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                        color: root.reachable ? "#ffffff" : "#99ffffff"
                        style: Text.Outline
                        styleColor: "#aa000000"
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.reachable && root.charge >= 0 ? (root.charge + "%") : "Offline"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                        color: root.reachable ? (root.charge <= 20 ? Theme.error : Theme.accent) : "#88ffffff"
                        style: Text.Outline
                        styleColor: "#aa000000"
                    }
                }

                Rectangle {
                    visible: root.deviceName.length > 0 && root.reachable && root.charge >= 0
                    Layout.fillWidth: true
                    height: 5
                    radius: 3
                    color: "#55000000"

                    Rectangle {
                        width: parent.width * (Math.min(100, Math.max(0, root.charge)) / 100)
                        height: parent.height
                        radius: 3
                        color: root.charge <= 20 ? Theme.error : Theme.accent
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        height: 22
                        radius: 6
                        color: mirrorMouse.containsMouse ? "#aa2a2a3c" : "#7711111b"
                        border.width: 1
                        border.color: "#44ffffff"
                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰄜  Mirror"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.bold: true
                            color: "#ffffff"
                        }

                        MouseArea {
                            id: mirrorMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/phone-mirror"])
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 22
                        radius: 6
                        color: root.vmonOn ? Theme.primaryContainer : (vmonMouse.containsMouse ? "#aa2a2a3c" : "#7711111b")
                        border.width: 1
                        border.color: root.vmonOn ? Theme.accent : "#44ffffff"
                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            anchors.centerIn: parent
                            text: root.vmonOn ? "󰍹  2nd ON" : "󰍹  2nd Screen"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.bold: true
                            color: root.vmonOn ? Theme.accent : "#ffffff"
                        }

                        MouseArea {
                            id: vmonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.vmonOn = !root.vmonOn
                                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/virtual-monitor", "toggle"])
                            }
                        }
                    }
                }
            }
        }
    }
}

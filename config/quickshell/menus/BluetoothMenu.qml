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
    property bool powered: false
    property bool scanning: false
    property var devices: []
    property string statusMsg: ""
    signal changed()

    function toggleMenu(): void {
        if (!root.open) {
            root.statusMsg = ""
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
        target: "bluetooth"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    function refresh() {
        scanProc.command = [
            "sh", "-c",
            "pwr=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); " +
            "printf 'PWR:%s\\n' \"$pwr\"; " +
            "bluetoothctl devices 2>/dev/null | while read -r _ mac name; do " +
            "  info=$(bluetoothctl info \"$mac\" 2>/dev/null); " +
            "  conn=$(printf '%s\\n' \"$info\" | awk '/Connected:/{print $2; exit}'); " +
            "  paired=$(printf '%s\\n' \"$info\" | awk '/Paired:/{print $2; exit}'); " +
            "  printf 'DEV:%s|%s|%s|%s\\n' \"$mac\" \"$conn\" \"$paired\" \"$name\"; " +
            "done"
        ]
        scanProc.running = true
    }

    function togglePower() {
        actionProc.command = ["bluetoothctl", "power", root.powered ? "off" : "on"]
        actionProc.running = true
    }

    function startScan() {
        root.scanning = true
        root.statusMsg = "Scanning..."
        btScanProc.running = true
    }

    function toggleDevice(mac, connected) {
        root.statusMsg = connected ? "Disconnecting..." : "Connecting..."
        actionProc.command = ["bluetoothctl", connected ? "disconnect" : "connect", mac]
        actionProc.running = true
    }

    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const items = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line.startsWith("PWR:")) {
                        root.powered = line.slice(4).trim() === "yes"
                        continue
                    }
                    if (line.startsWith("DEV:")) {
                        const parts = line.slice(4).split("|")
                        if (parts.length < 4) continue
                        items.push({
                            mac: parts[0],
                            connected: parts[1] === "yes",
                            paired: parts[2] === "yes",
                            name: parts.slice(3).join("|") || parts[0]
                        })
                    }
                }
                items.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
                root.devices = items
            }
        }
    }

    Process {
        id: btScanProc
        command: ["bluetoothctl", "--timeout", "5", "scan", "on"]
        onExited: {
            root.scanning = false
            root.statusMsg = ""
            root.refresh()
        }
    }

    Process {
        id: actionProc
        onExited: {
            root.statusMsg = ""
            root.refresh()
            root.changed()
        }
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 340
        maxPanelHeight: 440
        spacing: 10
        onCloseRequested: root.open = false

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: root.powered ? "󰂯  Bluetooth" : "󰂲  Bluetooth"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.bold: true
                color: "#ffffff"
                Layout.fillWidth: true
            }

            Rectangle {
                width: 28
                height: 24
                radius: 6
                color: Theme.surfaceContainerHigh
                Text {
                    anchors.centerIn: parent
                    text: root.scanning ? "󰑐" : "󰑓"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: "#ffffff"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.startScan()
                }
            }

            TogglePill {
                pillWidth: 44
                active: root.powered
                onToggled: root.togglePower()
            }
        }

        Text {
            visible: root.statusMsg.length > 0
            Layout.fillWidth: true
            text: root.statusMsg
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.accent
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(310, Math.max(48, root.devices.length * 42))
            clip: true
            spacing: 4
            model: root.devices
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 38
                radius: 8
                color: modelData.connected ? Theme.primaryContainer : Theme.surfaceContainer
                border.width: modelData.connected ? 1 : 0
                border.color: Theme.accent

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8

                    Text {
                        text: modelData.connected ? "󰂱" : "󰂯"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: modelData.connected ? Theme.accent : "#ffffff"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.name
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: modelData.connected
                        color: "#ffffff"
                        elide: Text.ElideRight
                    }

                    Text {
                        text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Available")
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: modelData.connected ? Theme.accent : Theme.textDim
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.toggleDevice(modelData.mac, modelData.connected)
                }
            }
        }
    }
}

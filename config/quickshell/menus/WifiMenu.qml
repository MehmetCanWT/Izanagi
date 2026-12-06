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
    property bool wifiEnabled: true
    property bool scanning: false
    property var networks: []
    property string promptSsid: ""
    property string statusMsg: ""
    property double openedAt: 0
    property bool vpnActive: false
    property string vpnMode: "system"
    property bool vpnSetupOk: false
    property bool vpnBusy: false
    readonly property string vpnScript: Quickshell.env("HOME") + "/.local/bin/vpn-mode"
    signal changed()

    Component.onCompleted: {
        root.refresh(false)
        root.refreshVpn()
    }

    function toggleMenu(): void {
        if (!root.open) {
            root.openedAt = Date.now()
            root.promptSsid = ""
            root.statusMsg = ""
            root.refresh(false)
            root.refreshVpn()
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
        target: "wifi"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    function refresh(rescan) {
        root.scanning = rescan
        scanProc.command = [
            "sh", "-c",
            "radio=$(nmcli radio wifi 2>/dev/null); " +
            "list=$(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list " + (rescan ? "--rescan yes" : "--rescan no") + " 2>/dev/null); " +
            "printf 'RADIO:%s\\n%s\\n' \"$radio\" \"$list\""
        ]
        scanProc.running = true
    }

    function toggleRadio() {
        if (!root.open || (Date.now() - root.openedAt) < 200) return
        actionProc.command = ["nmcli", "radio", "wifi", root.wifiEnabled ? "off" : "on"]
        actionProc.running = true
    }

    function connectNetwork(ssid, password) {
        root.statusMsg = "Connecting to " + ssid + "..."
        if (password && password.length > 0) {
            actionProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password]
        } else {
            actionProc.command = ["nmcli", "dev", "wifi", "connect", ssid]
        }
        root.promptSsid = ""
        actionProc.running = true
    }

    function disconnectNetwork(ssid) {
        root.statusMsg = "Disconnecting..."
        actionProc.command = ["nmcli", "con", "down", "id", ssid]
        actionProc.running = true
    }

    function parseVpnOutput(text) {
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (line.startsWith("ACTIVE:")) {
                root.vpnActive = line.slice(7).trim() === "on"
            } else if (line.startsWith("MODE:")) {
                const m = line.slice(5).trim()
                if (m === "system" || m === "discord") root.vpnMode = m
            } else if (line.startsWith("SETUP:")) {
                root.vpnSetupOk = line.slice(6).trim() === "1"
            }
        }
    }

    function refreshVpn() {
        if (!vpnStatusProc.running) {
            vpnStatusProc.command = [root.vpnScript, "status"]
            vpnStatusProc.running = true
        }
    }

    function toggleVpn() {
        if (!root.open || root.vpnBusy || (Date.now() - root.openedAt) < 200) return
        root.vpnBusy = true
        root.statusMsg = root.vpnActive
            ? "Disconnecting VPN..."
            : ("Connecting VPN (" + (root.vpnMode === "discord" ? "Discord" : "System") + ")...")
        vpnActionProc.command = root.vpnActive
            ? [root.vpnScript, "off"]
            : [root.vpnScript, "on", root.vpnMode]
        vpnActionProc.running = true
    }

    function selectVpnMode(mode) {
        if (!root.open || root.vpnBusy || (Date.now() - root.openedAt) < 200) return
        if (root.vpnMode === mode) return
        root.vpnBusy = true
        if (root.vpnActive) {
            root.statusMsg = "Switching VPN to " + (mode === "discord" ? "Discord" : "System") + "..."
        }
        vpnActionProc.command = [root.vpnScript, "set-mode", mode]
        vpnActionProc.running = true
    }

    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.scanning = false
                const lines = this.text.split("\n")
                const seen = {}
                const items = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line.startsWith("RADIO:")) {
                        root.wifiEnabled = line.slice(6).trim() === "enabled"
                        continue
                    }
                    const parts = line.split(":")
                    if (parts.length < 3) continue
                    const active = parts[0] === "*"
                    const ssid = parts[1]
                    if (!ssid || seen[ssid]) continue
                    seen[ssid] = true
                    const signal = parseInt(parts[2], 10) || 0
                    const sec = parts.slice(3).join(":")
                    items.push({ active, ssid, signal, secured: sec.length > 0 })
                }
                items.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
                root.networks = items
            }
        }
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            onStreamFinished: {
                const err = this.text.trim()
                root.statusMsg = err.length > 0 ? err.split("\n")[0] : ""
            }
        }
        onExited: {
            root.refresh(false)
            root.changed()
        }
    }

    Process {
        id: vpnStatusProc
        stdout: StdioCollector {
            onStreamFinished: root.parseVpnOutput(this.text)
        }
    }

    Process {
        id: vpnActionProc
        stdout: StdioCollector {
            onStreamFinished: root.parseVpnOutput(this.text)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const err = this.text.trim()
                if (err.length > 0) root.statusMsg = err.split("\n")[0]
            }
        }
        onExited: (exitCode) => {
            root.vpnBusy = false
            if (exitCode === 0) root.statusMsg = ""
            root.refreshVpn()
            root.changed()
        }
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 340
        maxPanelHeight: 540
        spacing: 10
        onCloseRequested: {
            if (root.promptSsid !== "") root.promptSsid = ""
            else root.open = false
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: root.wifiEnabled ? "󰤨  Wi-Fi" : "󰤭  Wi-Fi"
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
                    onClicked: root.refresh(true)
                }
            }

            TogglePill {
                pillWidth: 44
                active: root.wifiEnabled
                onToggled: root.toggleRadio()
            }
        }

        Rectangle {
            visible: root.promptSsid.length > 0
            Layout.fillWidth: true
            height: 36
            radius: 8
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.accent

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                spacing: 6

                TextInput {
                    id: passInput
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: "#ffffff"
                    clip: true
                    onVisibleChanged: {
                        if (visible) {
                            text = ""
                            forceActiveFocus()
                        }
                    }
                    Keys.onReturnPressed: root.connectNetwork(root.promptSsid, text)
                    Keys.onEscapePressed: root.promptSsid = ""

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Password for " + root.promptSsid + "..."
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textDim
                        visible: !passInput.text
                    }
                }
            }
        }

        Text {
            visible: root.statusMsg.length > 0
            Layout.fillWidth: true
            text: root.statusMsg
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.accent
            elide: Text.ElideRight
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(250, Math.max(48, root.networks.length * 42))
            clip: true
            spacing: 4
            model: root.networks
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 38
                radius: 8
                color: modelData.active ? Theme.primaryContainer : Theme.surfaceContainer
                border.width: modelData.active ? 1 : 0
                border.color: Theme.accent

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8

                    Text {
                        text: modelData.signal >= 70 ? "󰤨" : (modelData.signal >= 40 ? "󰤥" : "󰤟")
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: modelData.active ? Theme.accent : "#ffffff"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.ssid
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: modelData.active
                        color: "#ffffff"
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: modelData.secured
                        text: ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textDim
                    }

                    Text {
                        text: modelData.active ? "Connected" : (modelData.signal + "%")
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: modelData.active ? Theme.accent : Theme.textDim
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (modelData.active) root.disconnectNetwork(modelData.ssid)
                        else if (modelData.secured) root.promptSsid = modelData.ssid
                        else root.connectNetwork(modelData.ssid, "")
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.outlineVariant
            opacity: 0.45
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "󰖂  VPN · US"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
                color: root.vpnActive ? Theme.accent : "#ffffff"
                Layout.fillWidth: true
            }

            Text {
                text: root.vpnBusy
                    ? "Switching..."
                    : (root.vpnActive ? (root.vpnMode === "discord" ? "Discord" : "System") : "Off")
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: root.vpnActive ? Theme.accent : Theme.textDim
            }

            TogglePill {
                pillWidth: 44
                active: root.vpnActive
                enabled: !root.vpnBusy
                onToggled: root.toggleVpn()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                height: 30
                radius: 8
                color: root.vpnMode === "system"
                    ? (root.vpnActive ? Theme.primaryContainer : Theme.surfaceContainerHighest)
                    : Theme.surfaceContainer
                border.width: root.vpnMode === "system" ? 1 : 0
                border.color: Theme.accent
                opacity: root.vpnBusy ? 0.55 : 1.0

                Text {
                    anchors.centerIn: parent
                    text: "󰍹  System"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: root.vpnMode === "system"
                    color: root.vpnMode === "system" ? "#ffffff" : Theme.textDim
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.vpnBusy
                    onClicked: root.selectVpnMode("system")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 30
                radius: 8
                color: root.vpnMode === "discord"
                    ? (root.vpnActive ? Theme.primaryContainer : Theme.surfaceContainerHighest)
                    : Theme.surfaceContainer
                border.width: root.vpnMode === "discord" ? 1 : 0
                border.color: Theme.accent
                opacity: root.vpnBusy ? 0.55 : 1.0

                Text {
                    anchors.centerIn: parent
                    text: "󰙯  Discord"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: root.vpnMode === "discord"
                    color: root.vpnMode === "discord" ? "#ffffff" : Theme.textDim
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.vpnBusy
                    onClicked: root.selectVpnMode("discord")
                }
            }
        }
    }
}

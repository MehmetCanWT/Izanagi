import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    property bool wifiOn: false
    property bool btOn: false
    property int volPct: 0
    property bool volMuted: false
    property int brightPct: 100
    property int batPct: -1
    property bool batCharging: false
    property bool dndOn: false
    property int notifCount: 0
    property bool wakeLockOn: false
    property int wsRev: 0

    function togglePopup(target) {
        const all = ["calendar", "audio", "brightness", "wifi", "bluetooth", "battery", "notifications", "power"]
        const others = all.filter(t => t !== target).join(" ")
        Quickshell.execDetached(["sh", "-c", "for t in " + others + "; do qs ipc call $t closeIfOpen >/dev/null 2>&1; done; qs ipc call " + target + " toggle"])
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            const n = ev.name
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" || n === "activewindowv2" || n === "workspace" || n === "workspacev2") {
                Hyprland.refreshToplevels()
                bar.wsRev++
            }
        }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() {
            bar.wsRev++
        }
    }

    Timer {
        interval: 600
        running: true
        repeat: false
        onTriggered: {
            Hyprland.refreshToplevels()
            bar.wsRev++
        }
    }

    function focusedWorkspaceWindows(_rev, toplevels) {
        const fw = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
        if (fw <= 0) return []
        const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
        const items = []
        const list = toplevels ? [...toplevels] : [...Hyprland.toplevels.values]
        for (let i = 0; i < list.length; i++) {
            const t = list[i]
            if (!t) continue
            const tws = t.workspace ? t.workspace.id : (t.lastIpcObject && t.lastIpcObject.workspace ? t.lastIpcObject.workspace.id : -1)
            if (tws !== fw) continue
            const addr = t.address ? String(t.address) : ""
            const cls = (t.wayland && t.wayland.appId)
                ? String(t.wayland.appId)
                : ((t.lastIpcObject && t.lastIpcObject.class) ? String(t.lastIpcObject.class) : "")
            const entry = cls ? DesktopEntries.heuristicLookup(cls) : null
            const iconName = (entry && entry.icon) ? entry.icon : (cls ? cls.toLowerCase() : "")
            const path = iconName ? Quickshell.iconPath(iconName, true) : ""
            items.push({
                address: addr,
                icon: path || "",
                active: activeAddr.length > 0 && addr === activeAddr
            })
        }
        return items
    }

    property bool pendingFastRefresh: false

    function refreshFastStats() {
        if (fastStatsProc.running) {
            bar.pendingFastRefresh = true
        } else {
            fastStatsProc.running = true
        }
    }

    function refreshStats() {
        bar.refreshFastStats()
        if (!statsProc.running) statsProc.running = true
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: bar.refreshStats()
    }

    Timer {
        id: fastRefreshTimer
        interval: 80
        repeat: false
        onTriggered: bar.refreshFastStats()
    }

    Process {
        id: fastStatsProc
        command: [
            "sh", "-c",
            "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "br=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'); " +
            "printf '%s\\n%s\\n' \"$vol\" \"$br\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const volLine = (lines[0] || "").trim()
                if (volLine.length > 0) {
                    bar.volMuted = volLine.indexOf("[MUTED]") !== -1
                    const m = volLine.match(/Volume:\s*([0-9.]+)/)
                    if (m) bar.volPct = Math.round(parseFloat(m[1]) * 100)
                }
                const b = parseInt((lines[1] || "").trim(), 10)
                if (!isNaN(b)) bar.brightPct = b
            }
        }
        onExited: {
            if (bar.pendingFastRefresh) {
                bar.pendingFastRefresh = false
                fastStatsProc.running = true
            }
        }
    }

    Process {
        id: statsProc
        command: [
            "sh", "-c",
            "wifi=$(timeout 2 nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | head -n1 | cut -d: -f2-); " +
            "bt=$(timeout 2 bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); " +
            "bat_cap=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); " +
            "bat_st=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1); " +
            "printf '%s\\n%s\\n%s\\n%s\\n' \"$wifi\" \"$bt\" \"$bat_cap\" \"$bat_st\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                bar.wifiOn = (lines[0] || "").trim().length > 0
                bar.btOn = (lines[1] || "").trim() === "yes"

                const bc = parseInt((lines[2] || "").trim(), 10)
                bar.batPct = isNaN(bc) ? -1 : bc
                bar.batCharging = (lines[3] || "").trim() === "Charging"
            }
        }
    }

    function runAction(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd])
        fastRefreshTimer.restart()
    }

    Rectangle {
        anchors {
            fill: parent
            topMargin: 4
            leftMargin: 8
            rightMargin: 8
        }
        radius: 10
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
        clip: true

        // Center: Windows-taskbar style open apps in focused workspace
        Row {
            id: taskbarRow
            anchors.centerIn: parent
            spacing: 8
            z: 2

            Repeater {
                model: bar.focusedWorkspaceWindows(bar.wsRev, Hyprland.toplevels.values)
                delegate: Item {
                    required property var modelData
                    width: 24
                    height: 22

                    Image {
                        visible: modelData.icon.length > 0
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        source: modelData.icon
                        sourceSize: Qt.size(17, 17)
                        smooth: true
                        opacity: modelData.active ? 1.0 : 0.72
                    }

                    Text {
                        visible: modelData.icon.length === 0
                        anchors.centerIn: parent
                        text: "󰣆"
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        color: modelData.active ? "#ffffff" : Theme.textDim
                    }

                    Rectangle {
                        visible: modelData.active
                        anchors {
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                        }
                        width: 10
                        height: 2
                        radius: 1
                        color: Theme.accent
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: (mouse) => {
                            if (!modelData.address) return
                            const hex = modelData.address.startsWith("0x") ? modelData.address : ("0x" + modelData.address)
                            if (mouse.button === Qt.MiddleButton) {
                                Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + hex + "\" })")
                            } else {
                                Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + hex + "\" })")
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 12
            }
            spacing: 10

            // Left: Date & Time (clickable -> Calendar & Media) + Open Workspaces
            Rectangle {
                Layout.preferredWidth: clockLabel.implicitWidth + 12
                Layout.preferredHeight: 22
                radius: 6
                color: "transparent"

                Text {
                    id: clockLabel
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                    color: "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.togglePopup("calendar")
                }
            }

            Row {
                spacing: 5
                Repeater {
                    model: Hyprland.workspaces
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isActive: Hyprland.focusedWorkspace?.id === modelData.id
                        visible: modelData.id > 0
                        width: 26
                        height: 22
                        radius: 6
                        color: isActive ? Theme.accent : Theme.surfaceAlt

                        Text {
                            anchors.centerIn: parent
                            text: modelData.id
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: isActive
                            color: isActive ? Theme.onPrimary : "#ffffff"
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // System Tray Icons (left of controls)
            Row {
                visible: SystemTray.items.values.length > 0
                spacing: 8

                Repeater {
                    model: SystemTray.items
                    delegate: Item {
                        id: trayItem
                        required property var modelData
                        width: 20
                        height: 20

                        Image {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: modelData.icon
                            sourceSize: Qt.size(16, 16)
                            smooth: true
                        }

                        QsMenuAnchor {
                            id: trayMenu
                            menu: modelData.menu
                            anchor.window: bar
                            anchor.edges: Edges.Bottom
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (mouse) => {
                                const pt = trayItem.mapToItem(null, 0, 0)
                                trayMenu.anchor.rect = Qt.rect(pt.x, pt.y, trayItem.width, trayItem.height + 6)
                                if (mouse.button === Qt.LeftButton) {
                                    if (modelData.onlyMenu && modelData.hasMenu) trayMenu.open()
                                    else modelData.activate()
                                } else if (mouse.button === Qt.MiddleButton) {
                                    modelData.secondaryActivate()
                                } else if (mouse.button === Qt.RightButton) {
                                    if (modelData.hasMenu) trayMenu.open()
                                }
                            }
                        }
                    }
                }
            }

            // Prominent separator between tray and right controls
            Text {
                visible: SystemTray.items.values.length > 0
                text: "|"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.bold: true
                color: Theme.accent
            }

            // Right (left-to-right): Volume, Brightness, Wi-Fi, Bluetooth, Battery
            Rectangle {
                Layout.preferredWidth: volLabel.implicitWidth + 16
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                clip: true

                Text {
                    id: volLabel
                    anchors.centerIn: parent
                    text: (bar.volMuted ? "󰖁 " : "󰕾 ") + bar.volPct + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: bar.volMuted ? Theme.error : "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton || mouse.button === Qt.RightButton) {
                            bar.runAction("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                        } else {
                            bar.togglePopup("audio")
                        }
                    }
                    onWheel: (wheel) => {
                        if (wheel.angleDelta.y > 0) bar.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
                        else bar.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: brightLabel.implicitWidth + 16
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                clip: true

                Text {
                    id: brightLabel
                    anchors.centerIn: parent
                    text: "󰃠 " + bar.brightPct + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.togglePopup("brightness")
                    onWheel: (wheel) => {
                        if (wheel.angleDelta.y > 0) bar.runAction("brightnessctl -q set +5%")
                        else bar.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-")
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: wifiLabel.implicitWidth + 16
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                clip: true

                Text {
                    id: wifiLabel
                    anchors.centerIn: parent
                    text: bar.wifiOn ? "󰤨 Wi-Fi" : "󰤭 Off"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: bar.wifiOn ? "#ffffff" : "#a6adc8"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.togglePopup("wifi")
                }
            }

            Rectangle {
                Layout.preferredWidth: btLabel.implicitWidth + 16
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                clip: true

                Text {
                    id: btLabel
                    anchors.centerIn: parent
                    text: bar.btOn ? "󰂯" : "󰂲"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: bar.btOn ? Theme.accent : "#a6adc8"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.togglePopup("bluetooth")
                }
            }

            Rectangle {
                visible: bar.batPct >= 0
                Layout.preferredWidth: batLabel.implicitWidth + 16
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                border.width: bar.wakeLockOn ? 1 : 0
                border.color: Theme.accent
                clip: true

                Text {
                    id: batLabel
                    anchors.centerIn: parent
                    text: (bar.wakeLockOn ? "󰅶 " : (bar.batCharging ? "󰂄 " : (bar.batPct <= 20 ? "󰁺 " : "󰁹 "))) + bar.batPct + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: bar.wakeLockOn ? Theme.accent : ((!bar.batCharging && bar.batPct <= 20) ? Theme.error : "#ffffff")
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            Quickshell.execDetached(["qs", "ipc", "call", "battery", "toggleWakeLock"])
                        } else {
                            bar.togglePopup("battery")
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: notifLabel.implicitWidth + 14
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                border.width: bar.dndOn ? 1 : 0
                border.color: Theme.accent
                clip: true

                Text {
                    id: notifLabel
                    anchors.centerIn: parent
                    text: (bar.dndOn ? "󰂛" : "󰂚") + (bar.notifCount > 0 ? (" " + bar.notifCount) : "")
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: bar.dndOn ? Theme.accent : "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            Quickshell.execDetached(["qs", "ipc", "call", "notifications", "toggleDnd"])
                        } else {
                            bar.togglePopup("notifications")
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: pwrLabel.implicitWidth + 14
                Layout.preferredHeight: 22
                radius: 6
                color: Theme.surfaceAlt
                clip: true

                Text {
                    id: pwrLabel
                    anchors.centerIn: parent
                    text: "⏻"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.error
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.togglePopup("power")
                }
            }
        }
    }
}

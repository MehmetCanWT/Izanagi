import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import ".."
import "../components"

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
    property bool pendingFastRefresh: false
    property var menus: ({})

    function togglePopup(target) {
        const keys = Object.keys(bar.menus)
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            if (k !== target && bar.menus[k]) bar.menus[k].closeMenu()
        }
        if (bar.menus[target]) {
            bar.menus[target].toggleMenu()
        } else {
            Quickshell.execDetached(["qs", "ipc", "call", target, "toggle"])
        }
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

    function runAction(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd])
        fastRefreshTimer.restart()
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
            "wifi=$(nmcli -t -f TYPE,STATE dev 2>/dev/null | awk -F: '$1==\"wifi\" && $2==\"connected\"{print 1; exit}'); " +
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

        BarTaskbar {
            anchors.centerIn: parent
            z: 2
            windows: bar.focusedWorkspaceWindows(bar.wsRev, Hyprland.toplevels.values)
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 12
            }
            spacing: 10

            // Left: Date & Time + Workspaces
            Rectangle {
                Layout.preferredWidth: clockLabel.implicitWidth + 12
                Layout.preferredHeight: 22
                radius: 6
                color: clockMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                Behavior on color { ColorAnimation { duration: 110 } }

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
                    id: clockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: bar.togglePopup("calendar")
                }
            }

            BarWorkspaces {}

            Item { Layout.fillWidth: true }

            // Right: System Tray + Status Pills
            BarTray { anchorWindow: bar }

            BarPill {
                horizontalPadding: 16
                text: (bar.volMuted ? "󰖁 " : "󰕾 ") + bar.volPct + "%"
                textColor: bar.volMuted ? Theme.error : "#ffffff"
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.MiddleButton || mouse.button === Qt.RightButton) {
                        bar.runAction("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                    } else {
                        bar.togglePopup("audio")
                    }
                }
                onWheeled: (wheel) => {
                    if (wheel.angleDelta.y > 0) bar.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
                    else bar.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                }
            }

            BarPill {
                horizontalPadding: 16
                text: "󰃠 " + bar.brightPct + "%"
                onClicked: bar.togglePopup("brightness")
                onWheeled: (wheel) => {
                    if (wheel.angleDelta.y > 0) bar.runAction("brightnessctl -q set +5%")
                    else bar.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-")
                }
            }

            BarPill {
                horizontalPadding: 16
                text: bar.wifiOn ? "󰤨  Wi-Fi" : "󰤭  Off"
                textColor: bar.wifiOn ? "#ffffff" : Theme.textDim
                onClicked: bar.togglePopup("wifi")
            }

            BarPill {
                text: bar.btOn ? "󰂯" : "󰂲"
                textColor: bar.btOn ? Theme.accent : Theme.textDim
                onClicked: bar.togglePopup("bluetooth")
            }

            BarPill {
                visible: bar.batPct >= 0
                horizontalPadding: 16
                highlighted: bar.wakeLockOn
                text: (bar.wakeLockOn ? "󰅶 " : (bar.batCharging ? "󰂄 " : (bar.batPct <= 20 ? "󰁺 " : "󰁹 "))) + bar.batPct + "%"
                textColor: bar.wakeLockOn ? Theme.accent : ((!bar.batCharging && bar.batPct <= 20) ? Theme.error : "#ffffff")
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        if (bar.menus.battery) bar.menus.battery.wakeLock = !bar.menus.battery.wakeLock
                        else Quickshell.execDetached(["qs", "ipc", "call", "battery", "toggleWakeLock"])
                    } else {
                        bar.togglePopup("battery")
                    }
                }
            }

            BarPill {
                highlighted: bar.dndOn
                text: (bar.dndOn ? "󰂛" : "󰂚") + (bar.notifCount > 0 ? (" " + bar.notifCount) : "")
                textColor: bar.dndOn ? Theme.accent : "#ffffff"
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        if (bar.menus.notifications) bar.menus.notifications.dnd = !bar.menus.notifications.dnd
                        else Quickshell.execDetached(["qs", "ipc", "call", "notifications", "toggleDnd"])
                    } else {
                        bar.togglePopup("notifications")
                    }
                }
            }

            BarPill {
                text: "⏻"
                textColor: Theme.error
                onClicked: bar.togglePopup("power")
            }
        }
    }
}

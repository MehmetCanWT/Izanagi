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

    property bool wifiRadio: true
    property bool wifiOn: false
    property string vpnMode: ""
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

    function anchorItemFor(target) {
        if (target === "calendar") return clockPill
        if (target === "audio") return audioPill
        if (target === "brightness") return brightPill
        if (target === "wifi") return wifiPill
        if (target === "bluetooth") return btPill
        if (target === "battery") return batPill
        if (target === "notifications") return notifPill
        return null
    }

    function syncMenuAnchor(target) {
        const menu = bar.menus[target]
        const item = bar.anchorItemFor(target)
        if (menu && item && item.width > 0 && menu.anchorX !== undefined) {
            menu.anchorX = item.mapToItem(null, item.width / 2, 0).x
        }
    }

    function syncAllAnchors() {
        const targets = ["calendar", "audio", "brightness", "wifi", "bluetooth", "battery", "notifications"]
        for (let i = 0; i < targets.length; i++) {
            bar.syncMenuAnchor(targets[i])
        }
    }

    onWidthChanged: Qt.callLater(bar.syncAllAnchors)

    function togglePopup(target) {
        bar.syncAllAnchors()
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

    function scheduleFastRefresh() {
        fastRefreshTimer.restart()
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
            "radio=$(nmcli radio wifi 2>/dev/null); " +
            "conn=$(nmcli -t -f TYPE,STATE dev 2>/dev/null | awk -F: '$1==\"wifi\" && $2==\"connected\"{print 1; exit}'); " +
            "bt=$(timeout 1 bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); " +
            "bat_cap=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); " +
            "bat_st=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1); " +
            "vpn=$(nmcli -t -f NAME connection show --active 2>/dev/null | awk '$0==\"us-free-83-discord\"{print \"discord\"; exit} $0==\"us-free-83.protonvpn.tcp\"{print \"system\"; exit}'); " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n' \"$radio\" \"$conn\" \"$bt\" \"$bat_cap\" \"$bat_st\" \"$vpn\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const radio = (lines[0] || "").trim()
                if (radio.length > 0) bar.wifiRadio = radio === "enabled"
                bar.wifiOn = (lines[1] || "").trim().length > 0
                bar.btOn = (lines[2] || "").trim() === "yes"

                const bc = parseInt((lines[3] || "").trim(), 10)
                bar.batPct = isNaN(bc) ? -1 : bc
                bar.batCharging = (lines[4] || "").trim() === "Charging"
                bar.vpnMode = (lines[5] || "").trim()
                Qt.callLater(bar.syncAllAnchors)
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
                id: clockPill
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
                id: audioPill
                horizontalPadding: 16
                text: (bar.volMuted ? "󰖁 " : "󰕾 ") + bar.volPct + "%"
                textColor: bar.volMuted ? Theme.error : "#ffffff"
                onClicked: bar.togglePopup("audio")
                onWheeled: (wheel) => {
                    if (wheel.angleDelta.y > 0) {
                        bar.volPct = Math.min(100, bar.volPct + 5)
                        bar.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
                    } else {
                        bar.volPct = Math.max(0, bar.volPct - 5)
                        bar.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                    }
                }
            }

            BarPill {
                id: brightPill
                horizontalPadding: 16
                text: "󰃠 " + bar.brightPct + "%"
                onClicked: bar.togglePopup("brightness")
                onWheeled: (wheel) => {
                    if (wheel.angleDelta.y > 0) {
                        bar.brightPct = Math.min(100, bar.brightPct + 5)
                        bar.runAction("brightnessctl -q set +5%")
                    } else {
                        bar.brightPct = Math.max(1, bar.brightPct - 5)
                        bar.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-")
                    }
                }
            }

            BarPill {
                id: wifiPill
                horizontalPadding: 16
                highlighted: bar.vpnMode.length > 0
                text: (!bar.wifiRadio ? "󰤭  Off" : (bar.wifiOn ? "󰤨  Wi-Fi" : "󰤩  Wi-Fi"))
                    + (bar.vpnMode === "system" ? " 󰖂" : (bar.vpnMode === "discord" ? " 󰙯" : ""))
                textColor: bar.vpnMode.length > 0 ? Theme.accent : ((bar.wifiRadio && bar.wifiOn) ? "#ffffff" : Theme.textDim)
                onClicked: bar.togglePopup("wifi")
            }

            BarPill {
                id: btPill
                text: bar.btOn ? "󰂯" : "󰂲"
                textColor: bar.btOn ? Theme.accent : Theme.textDim
                onClicked: bar.togglePopup("bluetooth")
            }

            BarPill {
                id: batPill
                visible: bar.batPct >= 0
                horizontalPadding: 16
                highlighted: bar.wakeLockOn
                text: (bar.wakeLockOn ? "󰅶 " : (bar.batCharging ? "󰂄 " : (bar.batPct <= 20 ? "󰁺 " : "󰁹 "))) + bar.batPct + "%"
                textColor: bar.wakeLockOn ? Theme.accent : ((!bar.batCharging && bar.batPct <= 20) ? Theme.error : "#ffffff")
                onClicked: bar.togglePopup("battery")
            }

            BarPill {
                id: notifPill
                highlighted: bar.dndOn
                text: (bar.dndOn ? "󰂛" : "󰂚") + (bar.notifCount > 0 ? (" " + bar.notifCount) : "")
                textColor: bar.dndOn ? Theme.accent : "#ffffff"
                onClicked: bar.togglePopup("notifications")
            }

            BarPill {
                text: "⏻"
                textColor: Theme.error
                onClicked: bar.togglePopup("power")
            }
        }
    }
}

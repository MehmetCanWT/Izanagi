import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import ".."

PanelWindow {
    id: bar
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight + Theme.barMarginTop
    color: "transparent"

    property bool wifiRadio: true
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
    property var controlCenter: null

    function tabForTarget(target) {
        if (target === "calendar") return "calendar"
        if (target === "audio") return "audio"
        if (target === "brightness") return "display"
        if (target === "wifi") return "home"
        if (target === "network") return "network"
        if (target === "bluetooth") return "bluetooth"
        if (target === "battery") return "power"
        if (target === "notifications") return "notifications"
        if (target === "power") return "power"
        return "home"
    }

    function anchorItemFor(target) {
        if (target === "calendar") return clockItem
        if (target === "audio") return audioItem
        if (target === "brightness") return brightItem
        if (target === "wifi") return wifiItem
        if (target === "bluetooth") return btItem
        if (target === "battery") return batItem
        if (target === "notifications") return notifItem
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
        if (bar.controlCenter) {
            bar.controlCenter.toggleMenu(bar.tabForTarget(target))
            return
        }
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
                : ((t.lastIpcObject && (t.lastIpcObject.class || t.lastIpcObject.initialClass))
                    ? String(t.lastIpcObject.class || t.lastIpcObject.initialClass) : "")
            items.push({
                address: addr,
                icon: Theme.appIcon(cls),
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

    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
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
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n' \"$radio\" \"$conn\" \"$bt\" \"$bat_cap\" \"$bat_st\""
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
                const st = (lines[4] || "").trim()
                bar.batCharging = (st === "Charging" || st === "Full")
                Qt.callLater(bar.syncAllAnchors)
            }
        }
    }

    // Flat clickable slot used inside the status capsule and for standalone end buttons
    component BarSlot: Item {
        property bool active: false
        property color hoverBg: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
        property int hPad: 5
        default property alias content: slotContent.data
        signal clicked(var mouse)
        signal wheeled(var wheel)

        implicitWidth: slotContent.implicitWidth + hPad * 2
        implicitHeight: 22

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: slotMouse.containsMouse ? hoverBg : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        Row {
            id: slotContent
            anchors.centerIn: parent
            spacing: 4
        }

        MouseArea {
            id: slotMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: (mouse) => parent.clicked(mouse)
            onWheel: (wheel) => parent.wheeled(wheel)
        }
    }

    Rectangle {
        anchors {
            fill: parent
            topMargin: Theme.barMarginTop
            leftMargin: Theme.barMarginSide
            rightMargin: Theme.barMarginSide
        }
        radius: Theme.barRadius
        color: Theme.barBackground
        border.width: 1
        border.color: Theme.barBorder
        clip: true

        // Center: Taskbar (icons only, active workspace, max 280px)
        BarTaskbar {
            anchors.centerIn: parent
            z: 2
            maxWidth: 280
            windows: bar.focusedWorkspaceWindows(bar.wsRev, Hyprland.toplevels.values)
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 12
            }
            spacing: 8

            // Start: Clock + Workspaces (no plugins / AI usage)
            BarSlot {
                id: clockItem
                hPad: 4
                Layout.alignment: Qt.AlignVCenter
                onClicked: bar.togglePopup("calendar")

                Text {
                    text: bar.timeLocale.toString(clock.date, "ddd dd MMM  HH:mm")
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Normal
                    color: Theme.fg
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            BarWorkspaces {
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            // End: Tray drawer + Status capsule + Notifications + Session
            BarTray {
                anchorWindow: bar
                Layout.alignment: Qt.AlignVCenter
            }

            // Status capsule group (volume, brightness, wifi, bluetooth, battery)
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: statusRow.implicitWidth + 12
                implicitHeight: 24
                radius: 7
                color: Theme.capsuleBg

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 4

                    // Volume (icon + %) — right-click mutes instantly
                    BarSlot {
                        id: audioItem
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                bar.volMuted = !bar.volMuted
                                bar.runAction("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                            } else {
                                bar.togglePopup("audio")
                            }
                        }
                        onWheeled: (wheel) => {
                            if (wheel.angleDelta.y > 0) {
                                bar.volPct = Math.min(100, bar.volPct + 5)
                                bar.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
                            } else {
                                bar.volPct = Math.max(0, bar.volPct - 5)
                                bar.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                            }
                        }

                        Text {
                            text: bar.volMuted ? "󰖁" : (bar.volPct === 0 ? "󰕿" : (bar.volPct < 50 ? "󰖀" : "󰕾"))
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: bar.volMuted ? Theme.fgDim : Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: bar.volPct + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: bar.volMuted ? Theme.fgDim : Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Brightness (icon only) — right-click toggles Night Light
                    BarSlot {
                        id: brightItem
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton && bar.controlCenter) {
                                bar.controlCenter.setNightLight(!bar.controlCenter.nightLightOn, bar.controlCenter.nightTemp)
                            } else {
                                bar.togglePopup("brightness")
                            }
                        }
                        onWheeled: (wheel) => {
                            if (wheel.angleDelta.y > 0) {
                                bar.brightPct = Math.min(100, bar.brightPct + 5)
                                bar.runAction("brightnessctl -q set +5%")
                            } else {
                                bar.brightPct = Math.max(1, bar.brightPct - 5)
                                bar.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-")
                            }
                        }

                        Text {
                            text: bar.brightPct <= 33 ? "󰃞" : (bar.brightPct <= 66 ? "󰃟" : "󰖨")
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // WiFi (icon + label)
                    BarSlot {
                        id: wifiItem
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                bar.runAction("nmcli radio wifi " + (bar.wifiRadio ? "off" : "on"))
                            } else if (mouse.button === Qt.MiddleButton) {
                                bar.togglePopup("network")
                            } else {
                                bar.togglePopup("wifi")
                            }
                        }

                        Text {
                            text: !bar.wifiRadio ? "󰤭" : (bar.wifiOn ? "󰤨" : "󰤩")
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: (bar.wifiRadio && bar.wifiOn) ? Theme.fg : Theme.fgDim
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: bar.wifiRadio ? "WiFi" : "Off"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: (bar.wifiRadio && bar.wifiOn) ? Theme.fg : Theme.fgDim
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Bluetooth (icon only) — right-click toggles power
                    BarSlot {
                        id: btItem
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                bar.runAction("bluetoothctl power " + (bar.btOn ? "off" : "on"))
                            } else {
                                bar.togglePopup("bluetooth")
                            }
                        }

                        Text {
                            text: bar.btOn ? "󰂯" : "󰂲"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: bar.btOn ? Theme.fg : Theme.fgDim
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Battery (icon + %) — right-click toggles Caffeine
                    BarSlot {
                        id: batItem
                        visible: bar.batPct >= 0
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton && bar.controlCenter) {
                                bar.controlCenter.toggleCaffeine()
                            } else {
                                bar.togglePopup("battery")
                            }
                        }

                        Text {
                            text: bar.wakeLockOn ? "󰅶" : (bar.batCharging ? "󰚥" : (bar.batPct <= 20 ? "󰁺" : "󰁹"))
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: bar.wakeLockOn ? Theme.primary : ((!bar.batCharging && bar.batPct <= 20) ? Theme.error : Theme.fg)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: bar.batPct + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: bar.wakeLockOn ? Theme.primary : ((!bar.batCharging && bar.batPct <= 20) ? Theme.error : Theme.fg)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // Notifications bell + unread dot — right-click toggles DND
            BarSlot {
                id: notifItem
                hPad: 4
                Layout.alignment: Qt.AlignVCenter
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton && bar.controlCenter) {
                        if (bar.controlCenter.notifRef) bar.controlCenter.notifRef.dnd = !bar.controlCenter.notifRef.dnd
                        else bar.controlCenter.dndOn = !bar.controlCenter.dndOn
                    } else {
                        bar.togglePopup("notifications")
                    }
                }

                Item {
                    width: 18
                    height: 18
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: bar.dndOn ? "󰂛" : "󰂜"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        color: bar.dndOn ? Theme.primary : Theme.fg
                    }

                    Rectangle {
                        visible: bar.notifCount > 0 && !bar.dndOn
                        anchors {
                            top: parent.top
                            right: parent.right
                            topMargin: 1
                            rightMargin: 1
                        }
                        width: 6
                        height: 6
                        radius: 3
                        color: Theme.primary
                    }
                }
            }

            // Session / Power button
            BarSlot {
                id: powerItem
                hPad: 4
                Layout.alignment: Qt.AlignVCenter
                hoverBg: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
                onClicked: bar.togglePopup("power")

                Text {
                    text: "󰐥"
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    color: Theme.fg
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}

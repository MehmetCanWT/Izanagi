import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + Theme.barMarginTop + 2
    color: "transparent"

    property bool wifiRadio: true
    property bool wifiOn: false
    property bool btOn: false
    property int volPct: 0
    property bool volMuted: false
    property int brightPct: 100
    property int batPct: -1
    property bool batCharging: false
    property int cpuPct: 0
    property int cpuTemp: 0
    property double prevCpuUsed: 0
    property double prevCpuTot: 0
    property bool dndOn: false
    property int notifCount: 0
    property bool wakeLockOn: false
    property bool recordingOn: false
    property bool micActive: false
    property bool pendingFastRefresh: false
    property var controlCenter: null
    property var localSendMenu: null

    function tabForTarget(target) {
        const map = {
            calendar: "calendar",
            audio: "audio",
            brightness: "display",
            wifi: "home",
            network: "network",
            bluetooth: "bluetooth",
            battery: "power",
            notifications: "notifications",
            power: "power",
            system: "system"
        }
        return map[target] || "home"
    }

    function togglePopup(target) {
        if (bar.controlCenter) bar.controlCenter.toggleMenu(bar.tabForTarget(target))
    }

    function refreshFastStats() {
        if (fastStatsProc.running) bar.pendingFastRefresh = true
        else fastStatsProc.running = true
    }

    function refreshStats() {
        bar.refreshFastStats()
        if (!statsProc.running) statsProc.running = true
    }

    function scheduleFastRefresh() { fastRefreshTimer.restart() }

    function runAction(cmd, refreshSlow) {
        Quickshell.execDetached(["sh", "-c", cmd])
        fastRefreshTimer.restart()
        if (refreshSlow) slowRefreshTimer.restart()
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }

    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: bar.refreshFastStats() }
    Timer { interval: 6000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!statsProc.running) statsProc.running = true }
    Timer { id: fastRefreshTimer; interval: 80; repeat: false; onTriggered: bar.refreshFastStats() }
    Timer { id: slowRefreshTimer; interval: 350; repeat: false; onTriggered: if (!statsProc.running) statsProc.running = true }

    Process {
        id: fastStatsProc
        command: [
            "sh", "-c",
            "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "br=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'); " +
            "rec=0; pgrep -x wf-recorder >/dev/null 2>&1 && rec=1; " +
            "mic=0; pactl list short source-outputs 2>/dev/null | grep -q . && mic=1; " +
            "read -r _ u n s id io irq sirq st _ < /proc/stat; " +
            "cu=$((u+n+s+irq+sirq+st)); ct=$((cu+id+io)); " +
            "ctmp=0; for h in /sys/class/hwmon/hwmon*; do nm=$(cat \"$h/name\" 2>/dev/null); case \"$nm\" in coretemp|k10temp|zenpower|cpu_thermal) v=$(cat \"$h/temp1_input\" 2>/dev/null); [ -n \"$v\" ] && ctmp=$((v/1000)) && break;; esac; done; " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n' \"$vol\" \"$br\" \"$rec\" \"$mic\" \"$cu\" \"$ct\" \"$ctmp\""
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
                bar.recordingOn = (lines[2] || "").trim() === "1"
                bar.micActive = (lines[3] || "").trim() === "1"
                const cu = parseFloat(lines[4] || "0") || 0
                const ct = parseFloat(lines[5] || "0") || 0
                if (bar.prevCpuTot > 0 && ct > bar.prevCpuTot) {
                    bar.cpuPct = Math.max(0, Math.min(100, Math.round((cu - bar.prevCpuUsed) * 100 / (ct - bar.prevCpuTot))))
                }
                bar.prevCpuUsed = cu; bar.prevCpuTot = ct
                const t = parseInt((lines[6] || "").trim(), 10)
                if (!isNaN(t) && t > 0) bar.cpuTemp = t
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
            }
        }
    }

    // Floating disconnected pill-group top bar
    Item {
        anchors {
            fill: parent
            topMargin: Theme.barMarginTop + 2
            leftMargin: Theme.barMarginSide + 2
            rightMargin: Theme.barMarginSide + 2
        }

        // CENTER: Roman workspaces + dynamic media/game island (when active)
        Row {
            anchors.centerIn: parent
            spacing: 8
            z: 2

            BarWorkspaces { anchors.verticalCenter: parent.verticalCenter }

            BarIsland {
                anchors.verticalCenter: parent.verticalCenter
                onOpenSystem: bar.togglePopup("system")
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 8

            // LEFT 1: Clock pill (primary pastel)
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: clkRow.implicitWidth + 22
                implicitHeight: 30
                radius: 15
                color: Theme.primary
                Row {
                    id: clkRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: "󰥔"
                        font.family: Theme.fontFamily; font.pixelSize: 13
                        color: Theme.fgOnPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: bar.timeLocale.toString(clock.date, "HH:mm · dd MMM ddd")
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                        color: Theme.fgOnPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.togglePopup("calendar") }
            }

            // LEFT 2: CPU & Temp pill (tertiary pastel)
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: cpuRow.implicitWidth + 20
                implicitHeight: 30
                radius: 15
                color: Theme.tertiary
                Row {
                    id: cpuRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: ""
                        font.family: Theme.fontFamily; font.pixelSize: 12
                        color: Theme.fgOnTertiary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: bar.cpuPct + "%" + (bar.cpuTemp > 0 ? " · " + bar.cpuTemp + "°C" : "")
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                        color: Theme.fgOnTertiary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.togglePopup("system") }
            }

            Item { Layout.fillWidth: true }

            // RIGHT 1: Tray + LocalSend + REC/Mic pill
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: trayGroup.implicitWidth + 18
                implicitHeight: 30
                radius: 15
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.outlineVariant

                Row {
                    id: trayGroup
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        visible: bar.recordingOn
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: recRow.implicitWidth + 12
                        implicitHeight: 20
                        radius: 10
                        color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.22)
                        border.width: 1; border.color: Theme.error
                        Row {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: 4
                            Rectangle { width: 6; height: 6; radius: 3; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "REC"; font.family: Theme.fontFamily; font.pixelSize: 10; font.bold: true; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.runAction("pkill -INT -x wf-recorder", false) }
                    }

                    Rectangle {
                        visible: bar.micActive && !bar.recordingOn
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20; height: 20; radius: 10
                        color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
                        Text { anchors.centerIn: parent; text: "󰍬"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.error }
                    }

                    BarTray { anchorWindow: bar; anchors.verticalCenter: parent.verticalCenter }

                    BarSlot {
                        id: lsSlot
                        hPad: 4
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) Quickshell.execDetached(["localsend"])
                            else if (bar.localSendMenu) {
                                const pos = lsSlot.mapToItem(bar.contentItem, lsSlot.width / 2, 0).x
                                bar.localSendMenu.toggleMenu(pos)
                            }
                        }
                        Item {
                            width: 16; height: 16
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                anchors.centerIn: parent
                                text: "󰒊"
                                font.family: Theme.fontFamily; font.pixelSize: 13
                                color: (bar.localSendMenu && bar.localSendMenu.running) ? Theme.fg : Theme.fgDim
                            }
                            Rectangle {
                                visible: bar.localSendMenu && bar.localSendMenu.running
                                anchors { bottom: parent.bottom; right: parent.right }
                                width: 5; height: 5; radius: 3
                                color: Theme.gameAccent
                            }
                        }
                    }
                }
            }

            // RIGHT 2: Status capsule (Volume, Brightness, WiFi, BT, Bell)
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: statusRow.implicitWidth + 16
                implicitHeight: 30
                radius: 15
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.outlineVariant

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 4

                    BarSlot {
                        hPad: 4; anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) { bar.volMuted = !bar.volMuted; bar.runAction("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", false) }
                            else bar.togglePopup("audio")
                        }
                        onWheeled: (wheel) => {
                            if (wheel.angleDelta.y > 0) { bar.volPct = Math.min(100, bar.volPct + 5); bar.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", false) }
                            else { bar.volPct = Math.max(0, bar.volPct - 5); bar.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", false) }
                        }
                        Text {
                            text: bar.volMuted ? "󰖁" : (bar.volPct === 0 ? "󰕿" : (bar.volPct < 50 ? "󰖀" : "󰕾"))
                            font.family: Theme.fontFamily; font.pixelSize: 13
                            color: bar.volMuted ? Theme.fgDim : Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: bar.volPct + "%"
                            font.family: Theme.fontFamily; font.pixelSize: 11
                            color: bar.volMuted ? Theme.fgDim : Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    BarSlot {
                        hPad: 4; anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton && bar.controlCenter) bar.controlCenter.setNightLight(!bar.controlCenter.nightLightOn, bar.controlCenter.nightTemp)
                            else bar.togglePopup("brightness")
                        }
                        onWheeled: (wheel) => {
                            if (wheel.angleDelta.y > 0) { bar.brightPct = Math.min(100, bar.brightPct + 5); bar.runAction("brightnessctl -q set +5%", false) }
                            else { bar.brightPct = Math.max(1, bar.brightPct - 5); bar.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-", false) }
                        }
                        Text {
                            text: bar.brightPct <= 33 ? "󰃞" : (bar.brightPct <= 66 ? "󰃟" : "󰖨")
                            font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.fg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    BarSlot {
                        hPad: 4; anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                if (bar.controlCenter) bar.controlCenter.toggleWifi()
                                else bar.runAction("nmcli radio wifi " + (bar.wifiRadio ? "off" : "on"), true)
                                slowRefreshTimer.restart()
                            }
                            else if (mouse.button === Qt.MiddleButton) bar.togglePopup("network")
                            else bar.togglePopup("wifi")
                        }
                        Text {
                            text: !bar.wifiRadio ? "󰤭" : (bar.wifiOn ? "󰤨" : "󰤩")
                            font.family: Theme.fontFamily; font.pixelSize: 13
                            color: (bar.wifiRadio && bar.wifiOn) ? Theme.fg : Theme.fgDim
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    BarSlot {
                        hPad: 4; anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                if (bar.controlCenter) bar.controlCenter.toggleBt()
                                else bar.runAction("bluetoothctl power " + (bar.btOn ? "off" : "on"), true)
                                slowRefreshTimer.restart()
                            }
                            else bar.togglePopup("bluetooth")
                        }
                        Text {
                            text: bar.btOn ? "󰂯" : "󰂲"
                            font.family: Theme.fontFamily; font.pixelSize: 13
                            color: bar.btOn ? Theme.fg : Theme.fgDim
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    BarSlot {
                        hPad: 4; anchors.verticalCenter: parent.verticalCenter
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton && bar.controlCenter) {
                                if (bar.controlCenter.notifRef) bar.controlCenter.notifRef.dnd = !bar.controlCenter.notifRef.dnd
                                else bar.controlCenter.dndOn = !bar.controlCenter.dndOn
                            } else bar.togglePopup("notifications")
                        }
                        Item {
                            width: 16; height: 16
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                anchors.centerIn: parent
                                text: bar.dndOn ? "󰂛" : "󰂜"
                                font.family: Theme.fontFamily; font.pixelSize: 13
                                color: bar.dndOn ? Theme.primary : Theme.fg
                            }
                            Rectangle {
                                visible: bar.notifCount > 0 && !bar.dndOn
                                anchors { top: parent.top; right: parent.right }
                                width: 5; height: 5; radius: 3
                                color: Theme.primary
                            }
                        }
                    }
                }
            }

            // RIGHT 3: Battery pill (secondary pastel)
            Rectangle {
                visible: bar.batPct >= 0
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: batRow.implicitWidth + 20
                implicitHeight: 30
                radius: 15
                color: (!bar.batCharging && bar.batPct <= 20) ? Theme.error : Theme.secondary
                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: bar.wakeLockOn ? "󰅶" : (bar.batCharging ? "󰚥" : (bar.batPct <= 20 ? "󰁺" : "󰁹"))
                        font.family: Theme.fontFamily; font.pixelSize: 13
                        color: Theme.fgOnSecondary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: bar.batPct + "%"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                        color: Theme.fgOnSecondary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton && bar.controlCenter) bar.controlCenter.toggleCaffeine()
                        else bar.togglePopup("battery")
                    }
                }
            }

            // RIGHT 4: Power button circle
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 15
                color: pwrMa.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.25) : Theme.surfaceContainer
                border.width: 1
                border.color: pwrMa.containsMouse ? Theme.error : Theme.outlineVariant
                Text {
                    anchors.centerIn: parent
                    text: "󰐥"
                    font.family: Theme.fontFamily; font.pixelSize: 13
                    color: pwrMa.containsMouse ? Theme.error : Theme.fg
                }
                MouseArea {
                    id: pwrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: bar.togglePopup("power")
                }
            }
        }
    }
}

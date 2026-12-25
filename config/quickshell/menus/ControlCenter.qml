import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property string activeTab: "home"
    property int topOffset: Theme.barHeight + Theme.barMarginTop + 6
    property bool dndOn: false
    property var notifHistory: []
    property var notifRef: null

    property string userName: Quickshell.env("USER") || "user"
    property string hostName: ""
    property string uptimeText: ""
    property string kernelText: ""
    property string wmText: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "Hyprland" : (Quickshell.env("XDG_CURRENT_DESKTOP") || "Wayland")
    property string wallpaperPath: ""
    property int volPct: 0
    property bool volMuted: false
    property int micPct: 0
    property bool micMuted: false
    property int brightPct: 100
    property bool nightLightOn: false
    property int nightTemp: 4500
    property bool wifiRadio: true
    property bool wifiConnected: false
    property string wifiSsid: ""
    property var wifiList: []
    property bool wifiScanning: false
    property bool btPowered: false
    property var btList: []
    property bool btScanning: false
    property int batPct: -1
    property string batStatus: ""
    property string powerProfile: "balanced"
    property bool caffeineOn: false
    property int cpuPct: 0
    property int ramPct: 0
    property string ramText: ""
    property string diskText: ""
    property int gpuPct: -1
    property int prevCpuTotal: 0
    property int prevCpuIdle: 0
    property var audioSinks: []
    property var audioSources: []
    property string defaultSink: ""
    property string defaultSource: ""
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaStatus: ""
    property string mediaArt: ""
    property string mediaPos: "0:00"
    property string mediaLen: "0:00"
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()

    signal changed()

    readonly property var tabs: [
        { id: "home", title: "Home", icon: "󰋜" },
        { id: "power", title: "Power", icon: "󰓅" },
        { id: "audio", title: "Audio", icon: "󰕾" },
        { id: "display", title: "Display", icon: "󰍹" },
        { id: "system", title: "System", icon: "󰘚" },
        { id: "network", title: "WiFi", icon: "󰤨" },
        { id: "bluetooth", title: "Bluetooth", icon: "󰂯" },
        { id: "calendar", title: "Calendar", icon: "󰃭" },
        { id: "notifications", title: "Notifications", icon: "󰂜" }
    ]
    readonly property string activeTitle: (tabs.find(t => t.id === activeTab) || tabs[0]).title
    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }
    readonly property var m3Curve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]

    function openTab(tab): void {
        if (tab) root.activeTab = tab
        root.open = true
        postOpenRefresh.restart()
    }
    function toggleMenu(tab): void {
        const target = tab || "home"
        if (root.open && root.activeTab === target) root.open = false
        else root.openTab(target)
    }
    function closeMenu(): bool {
        if (!root.open) return false
        root.open = false
        return true
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(tab: string): void { root.toggleMenu(tab) }
        function openTab(tab: string): void { root.openTab(tab) }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    function fmtSecs(sec) {
        const s = Math.max(0, Math.floor(sec || 0))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }
    function refreshAll() {
        if (!overviewProc.running) overviewProc.running = true
        if (!mediaProc.running) mediaProc.running = true
        if (root.activeTab === "network") scanWifi()
        else if (root.activeTab === "bluetooth") scanBt()
        else if (root.activeTab === "audio") scanAudio()
        else if (root.activeTab === "system") { if (!sysStatsProc.running) sysStatsProc.running = true; sysInitTimer.restart() }
    }
    function runCmd(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd])
        delayedRefresh.restart()
    }
    function setVol(src, pct) {
        const v = Math.max(0, Math.min(100, Math.round(pct)))
        const node = src ? "@DEFAULT_AUDIO_SOURCE@" : "@DEFAULT_AUDIO_SINK@"
        if (src) { root.micPct = v; root.micMuted = false }
        else { root.volPct = v; root.volMuted = false; root.changed() }
        Quickshell.execDetached(["sh", "-c", `wpctl set-mute ${node} 0 && wpctl set-volume -l 1.0 ${node} ${(v / 100).toFixed(2)}`])
    }
    function setBrightness(pct) {
        root.brightPct = Math.max(1, Math.min(100, Math.round(pct)))
        Quickshell.execDetached(["brightnessctl", "-q", "set", root.brightPct + "%"])
        root.changed()
    }
    function setNightLight(on, temp) {
        const t = Math.max(2000, Math.min(6500, Math.round((temp || root.nightTemp) / 50) * 50))
        root.nightLightOn = on; root.nightTemp = t
        Quickshell.execDetached(on
            ? ["sh", "-c", `pkill -x hyprsunset 2>/dev/null || true; hyprsunset -t ${t} >/dev/null 2>&1 &`]
            : ["pkill", "-x", "hyprsunset"])
    }
    function toggleCaffeine() {
        root.caffeineOn = !root.caffeineOn
        Quickshell.execDetached(root.caffeineOn
            ? ["sh", "-c", "pkill -f '[i]zanagi-cc-caffeine' 2>/dev/null || true; systemd-inhibit --what=idle --who=Izanagi --why=izanagi-cc-caffeine sleep infinity >/dev/null 2>&1 &"]
            : ["pkill", "-f", "[i]zanagi-cc-caffeine"])
    }
    function setProfile(p) {
        root.powerProfile = p
        runCmd(`powerprofilesctl set ${p} 2>/dev/null || true`)
    }
    function cycleProfile() {
        const list = ["power-saver", "balanced", "performance"]
        setProfile(list[(list.indexOf(root.powerProfile) + 1) % list.length])
    }
    function scanWifi() { if (!wifiScanProc.running) { root.wifiScanning = true; wifiScanProc.running = true } }
    function scanBt() { if (!btScanProc.running) { root.btScanning = true; btScanProc.running = true } }
    function scanAudio() { if (!audioDevicesProc.running) audioDevicesProc.running = true }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer { id: sysInitTimer; interval: 450; repeat: false; onTriggered: { if (!sysStatsProc.running) sysStatsProc.running = true } }
    Timer { id: postOpenRefresh; interval: 240; onTriggered: root.refreshAll() }
    Timer { id: delayedRefresh; interval: 220; onTriggered: { root.refreshAll(); root.changed() } }
    Timer { interval: 12000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!overviewProc.running) overviewProc.running = true; if (!mediaProc.running) mediaProc.running = true; if (!sysStatsProc.running) sysStatsProc.running = true } }
    Timer { interval: 2500; running: root.open; repeat: true; onTriggered: { if (!overviewProc.running) overviewProc.running = true; if (!mediaProc.running) mediaProc.running = true; if (root.activeTab === "system" && !sysStatsProc.running) sysStatsProc.running = true; if (root.activeTab === "audio" && !audioDevicesProc.running) audioDevicesProc.running = true } }

    Process {
        id: overviewProc
        command: ["sh", "-c",
            'echo "HOST:$(uname -n)"; echo "UP:$(uptime -p | sed "s/^up //")"; echo "KRN:$(uname -r)"; ' +
            'echo "VOL:$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"; echo "MIC:$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null)"; ' +
            'echo "BR:$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %)"; echo "NL:$(pgrep -x hyprsunset >/dev/null && echo 1 || echo 0)"; ' +
            'echo "WR:$(nmcli radio wifi 2>/dev/null)"; echo "WS:$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: \'$1=="yes"{sub(/^yes:/,"");print;exit}\')"; ' +
            'echo "BT:$(timeout 1 bluetoothctl show 2>/dev/null | awk \'/Powered:/{print $2;exit}\')"; ' +
            'echo "BAT:$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)"; echo "BST:$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)"; ' +
            'echo "PP:$(powerprofilesctl get 2>/dev/null || echo balanced)"; echo "CAF:$(ps -eo args | grep -q \'[i]zanagi-cc-caffeine\' && echo 1 || echo 0)"; ' +
            'wp=$(sed -n "s/^[[:space:]]*path[[:space:]]*=[[:space:]]*//p" "$HOME/.config/hypr/hyprpaper.conf" 2>/dev/null | head -n1); ' +
            'echo "WP:$wp"'
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of this.text.split("\n")) {
                    const i = line.indexOf(":"); if (i < 0) continue
                    const k = line.slice(0, i), v = line.slice(i + 1).trim()
                    if (k === "HOST") root.hostName = v
                    else if (k === "UP") root.uptimeText = v
                    else if (k === "KRN") root.kernelText = v
                    else if (k === "VOL") { root.volMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) root.volPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "MIC") { root.micMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) root.micPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "BR" && !isNaN(parseInt(v, 10))) root.brightPct = parseInt(v, 10)
                    else if (k === "NL") root.nightLightOn = v === "1"
                    else if (k === "WR" && v) root.wifiRadio = v === "enabled"
                    else if (k === "WS") { root.wifiSsid = v; root.wifiConnected = v.length > 0 }
                    else if (k === "BT") root.btPowered = v === "yes"
                    else if (k === "BAT") root.batPct = isNaN(parseInt(v, 10)) ? -1 : parseInt(v, 10)
                    else if (k === "BST") root.batStatus = v
                    else if (k === "PP" && v) root.powerProfile = v
                    else if (k === "CAF") root.caffeineOn = v === "1"
                    else if (k === "WP" && v) root.wallpaperPath = v.replace(/^~/, Quickshell.env("HOME"))
                }
            }
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", 'st=$(playerctl status 2>/dev/null || true); [ -n "$st" ] || exit 0; meta=$(playerctl metadata --format "{{title}}\t{{artist}}\t{{mpris:artUrl}}\t{{position}}\t{{mpris:length}}" 2>/dev/null || true); printf "%s\t%s\n" "$st" "$meta"']
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = this.text.trim()
                if (!raw) { root.mediaStatus = root.mediaTitle = root.mediaArtist = root.mediaArt = ""; return }
                const p = raw.split("\t")
                root.mediaStatus = p[0] || ""; root.mediaTitle = p[1] || ""; root.mediaArtist = p[2] || ""; root.mediaArt = p[3] || ""
                root.mediaPos = root.fmtSecs((parseInt(p[4], 10) || 0) / 1e6)
                root.mediaLen = root.fmtSecs((parseInt(p[5], 10) || 0) / 1e6)
            }
        }
    }

    Process {
        id: wifiScanProc
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | head -n 20"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiScanning = false
                const seen = {}, out = []
                for (const l of this.text.split("\n")) {
                    const p = l.trim().split(":"); if (p.length < 3 || !p[1] || seen[p[1]]) continue
                    seen[p[1]] = true
                    out.push({ active: p[0] === "*", ssid: p[1], signal: parseInt(p[2], 10) || 0, sec: p[3] || "" })
                }
                root.wifiList = out
            }
        }
    }

    Process {
        id: btScanProc
        command: ["bash", "-c",
            "bluetoothctl devices 2>/dev/null | head -n 16 | while read -r _ m n; do " +
            "[ -n \"$m\" ] || continue; " +
            "i=$(timeout 1 bluetoothctl info \"$m\" 2>/dev/null || true); " +
            "c=$(printf '%s' \"$i\" | awk '/Connected:/{print $2; exit}'); " +
            "p=$(printf '%s' \"$i\" | awk '/Paired:/{print $2; exit}'); " +
            "printf '%s\\t%s\\t%s\\t%s\\n' \"$m\" \"$n\" \"${c:-no}\" \"${p:-no}\"; done"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.btScanning = false
                root.btList = this.text.split("\n").map(l => l.trim()).filter(Boolean).map(l => {
                    const p = l.split("\t")
                    return { mac: p[0] || "", name: p[1] || p[0] || "", connected: p[2] === "yes", paired: p[3] === "yes" }
                })
            }
        }
    }

    Process {
        id: audioDevicesProc
        command: ["python3", "-c",
            "import json, subprocess\n" +
            "def run(*a):\n" +
            "  try: return subprocess.check_output(a, text=True, stderr=subprocess.DEVNULL).strip()\n" +
            "  except Exception: return ''\n" +
            "def parse(kind):\n" +
            "  raw = run('pactl', '-f', 'json', 'list', kind)\n" +
            "  try: arr = json.loads(raw)\n" +
            "  except Exception: return []\n" +
            "  return [{'name': d.get('name',''), 'desc': d.get('description') or d.get('name','')} for d in arr if not d.get('name','').endswith('.monitor')]\n" +
            "print(json.dumps({'defaultSink': run('pactl','get-default-sink'), 'defaultSource': run('pactl','get-default-source'), 'sinks': parse('sinks'), 'sources': parse('sources')}))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.defaultSink = d.defaultSink || ""
                    root.defaultSource = d.defaultSource || ""
                    root.audioSinks = d.sinks || []
                    root.audioSources = d.sources || []
                } catch (e) {}
            }
        }
    }

    Process {
        id: sysStatsProc
        command: ["bash", "-c",
            "read -r _ u n s id io irq sirq st _ < /proc/stat; " +
            "printf 'CPU:%d:%d\\n' \"$((u+n+s+irq+sirq+st+id+io))\" \"$((id+io))\"; " +
            "awk '/MemTotal:/{t=$2} /MemAvailable:/{a=$2} END{u=t-a; printf \"MEM:%d:%.1f:%.1f\\n\", u*100/t, u/1048576, t/1048576}' /proc/meminfo; " +
            "df -h / | awk 'NR==2{printf \"DISK:%s / %s (%s)\\n\", $3, $2, $5}'; " +
            "if command -v nvidia-smi >/dev/null 2>&1; then g=$(timeout 1 nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' '); [ -n \"$g\" ] && printf 'GPU:%s\\n' \"$g\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const l of this.text.split("\n").map(x => x.trim())) {
                    if (l.startsWith("CPU:")) {
                        const p = l.split(":"), tot = +p[1] || 0, idle = +p[2] || 0
                        if (root.prevCpuTotal > 0 && tot > root.prevCpuTotal) root.cpuPct = Math.round(100 * (1 - (idle - root.prevCpuIdle) / (tot - root.prevCpuTotal)))
                        root.prevCpuTotal = tot; root.prevCpuIdle = idle
                    } else if (l.startsWith("MEM:")) { const p = l.split(":"); root.ramPct = +p[1] || 0; root.ramText = p[2] + " / " + p[3] + " GB" }
                    else if (l.startsWith("DISK:")) root.diskText = l.slice(5)
                    else if (l.startsWith("GPU:")) root.gpuPct = isNaN(+l.slice(4)) ? -1 : +l.slice(4)
                }
            }
        }
    }

    PanelWindow {
        id: win
        visible: root.open || card.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        // Hardware SDF shadow (zero MultiEffect overhead)
        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 30
            spread: 2
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(0, 0, 0, 0.58 * card.opacity)
            transform: Translate { y: cardSlide.y }
        }

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.topOffset
            width: 556
            height: 432
            radius: 18
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.ccPanelBorder
            focus: root.open
            opacity: root.open ? 1.0 : 0.0

            transform: Translate {
                id: cardSlide
                y: root.open ? 0 : -12
                Behavior on y { NumberAnimation { duration: root.open ? 220 : 140; easing.type: Easing.BezierSpline; easing.bezierCurve: root.m3Curve } }
            }
            Behavior on opacity { NumberAnimation { duration: root.open ? 170 : 120; easing.type: Easing.OutCubic } }

            Keys.onEscapePressed: root.open = false
            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            RowLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 12

                // Left rail
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.fillHeight: true
                    radius: 14
                    color: Theme.ccRailBg
                    border.width: 1
                    border.color: Theme.ccCardBorder

                    ColumnLayout {
                        anchors { fill: parent; margins: 5 }
                        spacing: 4
                        Repeater {
                            model: root.tabs
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: root.activeTab === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 10
                                color: sel ? Theme.primary : (rm.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                                border.width: sel ? 1 : 0
                                border.color: Theme.ccActiveBorder
                                Behavior on color { ColorAnimation { duration: 100 } }
                                Text { anchors.centerIn: parent; text: modelData.icon; font.family: Theme.fontFamily; font.pixelSize: 16; color: sel ? Theme.fgOnPrimary : Theme.fg }
                                MouseArea {
                                    id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activeTab = modelData.id
                                        if (modelData.id === "network") root.scanWifi()
                                        else if (modelData.id === "bluetooth") root.scanBt()
                                        else if (modelData.id === "audio") root.scanAudio()
                                        else if (modelData.id === "system") { if (!sysStatsProc.running) sysStatsProc.running = true; sysInitTimer.restart() }
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                // Content column
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        spacing: 8
                        Text { text: root.activeTitle; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.primary; Layout.fillWidth: true }
                        Repeater {
                            model: [{ icon: "󰐥", act: "power" }, { icon: "󰅖", act: "close" }]
                            delegate: Rectangle {
                                required property var modelData
                                width: 30; height: 30; radius: 9
                                color: hm.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                                border.width: 1; border.color: Theme.ccCardBorder
                                Behavior on color { ColorAnimation { duration: 100 } }
                                Text { anchors.centerIn: parent; text: modelData.icon; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                                MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act === "close" ? (root.open = false) : (root.activeTab = "power") }
                            }
                        }
                    }

                    // HOME TAB
                    ColumnLayout {
                        visible: root.activeTab === "home"
                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10

                        ClippingRectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 152
                            radius: 14; color: Theme.ccCardBg; contentUnderBorder: true
                            border.width: 1; border.color: Theme.ccCardBorder

                            Image {
                                anchors.fill: parent
                                visible: root.wallpaperPath.length > 0
                                source: root.wallpaperPath ? ("file://" + root.wallpaperPath) : ""
                                sourceSize: Qt.size(540, 180)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true; cache: true; smooth: true
                            }
                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.84) }
                                    GradientStop { position: 0.56; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.46) }
                                    GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.16) }
                                }
                            }
                            ColumnLayout {
                                anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
                                spacing: 3
                                Text { text: root.userName; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true; color: Theme.fg }
                                Text { text: root.userName + (root.hostName ? "@" + root.hostName : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                                Item { Layout.preferredHeight: 4 }
                                Text { text: root.uptimeText ? "Uptime - " + root.uptimeText : ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
                                Text { text: "Quickshell 0.3.2"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                                Text { text: root.wmText + (root.kernelText ? " · " + root.kernelText : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10

                            ColumnLayout {
                                Layout.fillWidth: true; Layout.preferredWidth: 266; Layout.fillHeight: true; spacing: 10

                                // Media card
                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                                    RowLayout {
                                        anchors { fill: parent; margins: 12 }
                                        spacing: 12
                                        ClippingRectangle {
                                            Layout.preferredWidth: 78; Layout.preferredHeight: 78
                                            radius: 11; color: Theme.surfaceContainerHigh; contentUnderBorder: true
                                            border.width: 1; border.color: Theme.ccCardBorder
                                            Image { anchors.fill: parent; visible: root.mediaArt.length > 0; source: root.mediaArt; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
                                            Text { anchors.centerIn: parent; visible: !root.mediaArt; text: "󰎆"; font.family: Theme.fontFamily; font.pixelSize: 28; color: Theme.fgDim }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 3
                                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.mediaTitle || "Not Playing"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg }
                                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.mediaArtist || "No active player"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                                            Text { visible: root.mediaStatus.length > 0; text: root.mediaStatus + " · " + root.mediaPos + " / " + root.mediaLen; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                                            RowLayout {
                                                visible: root.mediaStatus.length > 0; Layout.topMargin: 2; spacing: 12
                                                Repeater {
                                                    model: [
                                                        { g: "󰒮", c: "previous", col: Theme.fg },
                                                        { g: root.mediaStatus === "Playing" ? "󰏤" : "󰐊", c: "play-pause", col: Theme.primary },
                                                        { g: "󰒭", c: "next", col: Theme.fg }
                                                    ]
                                                    delegate: Text {
                                                        required property var modelData
                                                        text: modelData.g; font.family: Theme.fontFamily; font.pixelSize: 16; color: modelData.col
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd("playerctl -i kdeconnect " + modelData.c) }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Clock card
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 80
                                    radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                                        spacing: 14
                                        Text { text: root.timeLocale.toString(clock.date, "HH:mm"); font.family: Theme.fontFamily; font.pixelSize: 28; font.bold: true; color: Theme.primary }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 3
                                            Text { text: root.timeLocale.toString(clock.date, "dddd, dd-MM-yyyy"); font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fg }
                                            Text { text: `󰕾 ${root.volPct}%  󰖨 ${root.brightPct}%` + (root.batPct >= 0 ? `  󰁹 ${root.batPct}%` : ""); font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                                        }
                                    }
                                }
                            }

                            // 2x3 Quick Toggle Grid
                            GridLayout {
                                Layout.fillWidth: true; Layout.preferredWidth: 196; Layout.fillHeight: true
                                columns: 2; rowSpacing: 8; columnSpacing: 8
                                Repeater {
                                    model: [
                                        { icon: !root.wifiRadio ? "󰤭" : (root.wifiConnected ? "󰤨" : "󰤩"), label: !root.wifiRadio ? "WiFi Off" : (root.wifiSsid || "WiFi"), active: root.wifiRadio && root.wifiConnected, id: "wifi" },
                                        { icon: "󰅶", label: "Caffeine", active: root.caffeineOn, id: "caffeine" },
                                        { icon: root.btPowered ? "󰂯" : "󰂲", label: "Bluetooth", active: root.btPowered, id: "bt" },
                                        { icon: "󰖔", label: "Night Light", active: root.nightLightOn, id: "nl" },
                                        { icon: root.dndOn ? "󰂛" : "󰂜", label: "DND", active: root.dndOn, id: "dnd" },
                                        { icon: root.powerProfile === "performance" ? "󰓅" : (root.powerProfile === "power-saver" ? "󰌪" : "󰾅"), label: root.powerProfile === "performance" ? "Performance" : (root.powerProfile === "power-saver" ? "Saver" : "Balanced"), active: root.powerProfile === "performance", id: "pp" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.fillHeight: true
                                        radius: 13
                                        color: tm.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                                        border.width: 1; border.color: modelData.active ? Theme.ccActiveBorder : Theme.ccCardBorder
                                        Rectangle {
                                            anchors.fill: parent; radius: 13; visible: modelData.active
                                            gradient: Gradient { GradientStop { position: 0.0; color: Theme.ccPrimaryTop } GradientStop { position: 1.0; color: Theme.primary } }
                                            border.width: 1; border.color: Theme.ccActiveBorder
                                        }
                                        ColumnLayout {
                                            anchors.centerIn: parent; width: parent.width - 14; spacing: 5
                                            Text { Layout.alignment: Qt.AlignHCenter; text: modelData.icon; font.family: Theme.fontFamily; font.pixelSize: 18; color: modelData.active ? Theme.fgOnPrimary : Theme.fg }
                                            Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: modelData.active ? Font.DemiBold : Font.Medium; color: modelData.active ? Theme.fgOnPrimary : Theme.fg }
                                        }
                                        MouseArea {
                                            id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            onClicked: (m) => {
                                                const id = modelData.id
                                                if (m.button === Qt.RightButton) {
                                                    if (id === "wifi") { root.activeTab = "network"; root.scanWifi() }
                                                    else if (id === "bt") { root.activeTab = "bluetooth"; root.scanBt() }
                                                    else if (id === "nl") root.activeTab = "display"
                                                    else if (id === "dnd") root.activeTab = "notifications"
                                                    else if (id === "pp") root.activeTab = "power"
                                                    return
                                                }
                                                if (id === "wifi") root.runCmd("nmcli radio wifi " + (root.wifiRadio ? "off" : "on"))
                                                else if (id === "caffeine") root.toggleCaffeine()
                                                else if (id === "bt") root.runCmd("bluetoothctl power " + (root.btPowered ? "off" : "on"))
                                                else if (id === "nl") root.setNightLight(!root.nightLightOn, root.nightTemp)
                                                else if (id === "dnd") { if (root.notifRef) root.notifRef.dnd = !root.notifRef.dnd; else root.dndOn = !root.dndOn }
                                                else if (id === "pp") root.cycleProfile()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // AUDIO TAB
                    ColumnLayout {
                        visible: root.activeTab === "audio"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 8
                        Repeater {
                            model: [{ src: false, label: root.volMuted ? "󰖁  Output (Muted)" : "󰕾  Output", pct: root.volPct, muted: root.volMuted, col: Theme.primary }, { src: true, label: root.micMuted ? "󰍭  Microphone (Muted)" : "󰍬  Microphone", pct: root.micPct, muted: root.micMuted, col: Theme.secondary }]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; Layout.preferredHeight: 74; radius: 13; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                                ColumnLayout {
                                    anchors { fill: parent; margins: 12 } spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                                        Text { text: modelData.pct + "%"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                                        TogglePill { active: !modelData.muted; activeText: "ON"; inactiveText: "MUTE"; onToggled: root.runCmd("wpctl set-mute " + (modelData.src ? "@DEFAULT_AUDIO_SOURCE@" : "@DEFAULT_AUDIO_SINK@") + " toggle") }
                                    }
                                    SliderBar { value: modelData.pct; fillColor: modelData.muted ? Theme.fgDim : modelData.col; onMoved: (v) => root.setVol(modelData.src, v) }
                                }
                            }
                        }

                        // Output & Input device pickers
                        Flickable {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            clip: true; contentHeight: devCol.implicitHeight
                            ColumnLayout {
                                id: devCol; width: parent.width; spacing: 6
                                Text { text: "Output Devices"; font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.fgDim; Layout.topMargin: 2 }
                                Repeater {
                                    model: root.audioSinks
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool active: modelData.name === root.defaultSink
                                        Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 9
                                        color: active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.ccCardBg
                                        border.width: 1; border.color: active ? Theme.primary : Theme.ccCardBorder
                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 } spacing: 8
                                            Text { text: active ? "󰕾" : "󰓃"; font.family: Theme.fontFamily; font.pixelSize: 13; color: active ? Theme.primary : Theme.fgDim }
                                            Text { text: modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                            Text { visible: active; text: "Active"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.primary }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd("pactl set-default-sink '" + modelData.name.replace(/'/g, "'\\''") + "'") }
                                    }
                                }
                                Text { text: "Input Devices"; font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.fgDim; Layout.topMargin: 4 }
                                Repeater {
                                    model: root.audioSources
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool active: modelData.name === root.defaultSource
                                        Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 9
                                        color: active ? Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.22) : Theme.ccCardBg
                                        border.width: 1; border.color: active ? Theme.secondary : Theme.ccCardBorder
                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 } spacing: 8
                                            Text { text: active ? "󰍬" : "󰍭"; font.family: Theme.fontFamily; font.pixelSize: 13; color: active ? Theme.secondary : Theme.fgDim }
                                            Text { text: modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                            Text { visible: active; text: "Active"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.secondary }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd("pactl set-default-source '" + modelData.name.replace(/'/g, "'\\''") + "'") }
                                    }
                                }
                            }
                        }
                    }

                    // DISPLAY TAB
                    ColumnLayout {
                        visible: root.activeTab === "display"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 92; radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                            ColumnLayout {
                                anchors { fill: parent; margins: 16 } spacing: 10
                                RowLayout { Layout.fillWidth: true; Text { text: "󰖨  Brightness"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true } Text { text: root.brightPct + "%"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim } }
                                SliderBar { minValue: 1; maxValue: 100; value: root.brightPct; fillColor: Theme.primary; onMoved: (v) => root.setBrightness(v) }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 152; radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                            ColumnLayout {
                                anchors { fill: parent; margins: 16 } spacing: 10
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "󰖔  Blue Light Filter"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                                    Text { text: root.nightLightOn ? root.nightTemp + "K" : "Off · " + root.nightTemp + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: root.nightLightOn ? Theme.primary : Theme.fgDim }
                                    TogglePill { active: root.nightLightOn; onToggled: root.setNightLight(!root.nightLightOn, root.nightTemp) }
                                }
                                SliderBar { minValue: 2000; maxValue: 6500; value: root.nightTemp; fillColor: Theme.tertiary; onMoved: (v) => root.setNightLight(true, v) }
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    Repeater {
                                        model: [2700, 3500, 4500, 5500]
                                        delegate: Rectangle {
                                            required property int modelData
                                            readonly property bool sel: root.nightLightOn && Math.abs(root.nightTemp - modelData) <= 50
                                            Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 9
                                            color: sel ? Theme.primary : Theme.surfaceContainerHigh; border.width: 1; border.color: sel ? Theme.ccActiveBorder : Theme.ccCardBorder
                                            Text { anchors.centerIn: parent; text: modelData + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: sel ? Theme.fgOnPrimary : Theme.fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setNightLight(true, modelData) }
                                        }
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // SYSTEM TAB
                    ColumnLayout {
                        visible: root.activeTab === "system"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                        Repeater {
                            model: [{ l: "CPU", v: root.cpuPct + "%", p: root.cpuPct, c: Theme.primary }, { l: "RAM", v: root.ramText || root.ramPct + "%", p: root.ramPct, c: Theme.secondary }, { l: "GPU", v: root.gpuPct >= 0 ? root.gpuPct + "%" : "N/A", p: Math.max(0, root.gpuPct), c: Theme.tertiary }]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; Layout.preferredHeight: 72; radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                                ColumnLayout {
                                    anchors { fill: parent; margins: 14 } spacing: 8
                                    RowLayout { Layout.fillWidth: true; Text { text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true } Text { text: modelData.v; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim } }
                                    Rectangle { Layout.fillWidth: true; height: 7; radius: 4; color: Theme.sliderTrack; Rectangle { width: parent.width * Math.max(0, Math.min(1, modelData.p / 100)); height: parent.height; radius: 4; color: modelData.c; Behavior on width { NumberAnimation { duration: 180 } } } }
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 62; radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                            RowLayout { anchors { fill: parent; margins: 14 } Text { text: "Disk (/)"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true } Text { text: root.diskText || "—"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim } }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // POWER TAB
                    ColumnLayout {
                        visible: root.activeTab === "power"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 74; radius: 14; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                            RowLayout {
                                anchors { fill: parent; margins: 16 }
                                Text { text: (root.batStatus === "Charging" || root.batStatus === "Full") ? "󰚥" : "󰁹"; font.family: Theme.fontFamily; font.pixelSize: 24; color: Theme.primary }
                                ColumnLayout { Layout.fillWidth: true; Text { text: root.batPct >= 0 ? "Battery " + root.batPct + "%" : "AC Power"; font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.fg } Text { text: root.batStatus || "Unknown"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim } }
                                TogglePill { active: root.caffeineOn; activeText: "AWAKE"; inactiveText: "IDLE"; pillWidth: 56; onToggled: root.toggleCaffeine() }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Repeater {
                                model: [{ id: "power-saver", l: "Saver", i: "󰌪" }, { id: "balanced", l: "Balanced", i: "󰾅" }, { id: "performance", l: "Performance", i: "󰓅" }]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool sel: root.powerProfile === modelData.id
                                    Layout.fillWidth: true; Layout.preferredHeight: 64; radius: 13; color: sel ? Theme.primary : Theme.ccCardBg; border.width: 1; border.color: sel ? Theme.ccActiveBorder : Theme.ccCardBorder
                                    ColumnLayout { anchors.centerIn: parent; spacing: 4; Text { Layout.alignment: Qt.AlignHCenter; text: modelData.i; font.family: Theme.fontFamily; font.pixelSize: 18; color: sel ? Theme.fgOnPrimary : Theme.fg } Text { Layout.alignment: Qt.AlignHCenter; text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 11; color: sel ? Theme.fgOnPrimary : Theme.fg } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setProfile(modelData.id) }
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Repeater {
                                model: [
                                    { l: "Lock", i: "󰌾", c: "qs ipc call lock lock", d: false },
                                    { l: "Log Out", i: "󰍃", c: "if [ -n \"${HYPRLAND_INSTANCE_SIGNATURE:-}\" ] && command -v hyprctl >/dev/null 2>&1; then hyprctl dispatch exit; else loginctl terminate-session \"${XDG_SESSION_ID:-}\" 2>/dev/null || loginctl terminate-user \"$USER\"; fi", d: false },
                                    { l: "Reboot", i: "󰜉", c: "systemctl reboot", d: false },
                                    { l: "Shutdown", i: "󰐥", c: "systemctl poweroff", d: true }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true; Layout.preferredHeight: 68; radius: 13; color: am.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg; border.width: 1; border.color: modelData.d ? Theme.error : Theme.ccCardBorder
                                    ColumnLayout { anchors.centerIn: parent; spacing: 4; Text { Layout.alignment: Qt.AlignHCenter; text: modelData.i; font.family: Theme.fontFamily; font.pixelSize: 18; color: modelData.d ? Theme.error : Theme.fg } Text { Layout.alignment: Qt.AlignHCenter; text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg } }
                                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.open = false; Quickshell.execDetached(["sh", "-c", modelData.c]) } }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // NETWORK TAB
                    ColumnLayout {
                        visible: root.activeTab === "network"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: root.wifiConnected ? "Connected: " + root.wifiSsid : (root.wifiRadio ? "Disconnected" : "WiFi Off"); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; Layout.fillWidth: true; elide: Text.ElideRight }
                            Rectangle { Layout.preferredWidth: 64; Layout.preferredHeight: 26; radius: 8; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder; Text { anchors.centerIn: parent; text: root.wifiScanning ? "..." : "Scan"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.scanWifi() } }
                            TogglePill { active: root.wifiRadio; onToggled: root.runCmd("nmcli radio wifi " + (root.wifiRadio ? "off" : "on")) }
                        }
                        ListView {
                            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6; model: root.wifiList
                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width; height: 42; radius: 11
                                color: modelData.active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.ccCardBg; border.width: 1; border.color: modelData.active ? Theme.primary : Theme.ccCardBorder
                                RowLayout { anchors { fill: parent; leftMargin: 12; rightMargin: 12 } spacing: 10; Text { text: "󰤨"; font.family: Theme.fontFamily; font.pixelSize: 15; color: modelData.active ? Theme.primary : Theme.fgDim } Text { text: modelData.ssid; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true } Text { text: modelData.signal + "%"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim } Text { visible: modelData.sec.length > 0; text: "󰌾"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim } }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { const s = modelData.ssid.replace(/'/g, "'\\''"); root.runCmd(modelData.active ? `nmcli connection down id '${s}'` : `nmcli dev wifi connect '${s}'`) } }
                            }
                        }
                    }

                    // BLUETOOTH TAB
                    ColumnLayout {
                        visible: root.activeTab === "bluetooth"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: root.btPowered ? "Bluetooth On" : "Bluetooth Off"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; Layout.fillWidth: true }
                            Rectangle { Layout.preferredWidth: 64; Layout.preferredHeight: 26; radius: 8; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder; Text { anchors.centerIn: parent; text: root.btScanning ? "..." : "Scan"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["bluetoothctl", "--timeout", "4", "scan", "on"]); root.scanBt() } } }
                            TogglePill { active: root.btPowered; onToggled: root.runCmd("bluetoothctl power " + (root.btPowered ? "off" : "on")) }
                        }
                        ListView {
                            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6; model: root.btList
                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width; height: 42; radius: 11
                                color: modelData.connected ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.ccCardBg; border.width: 1; border.color: modelData.connected ? Theme.primary : Theme.ccCardBorder
                                RowLayout { anchors { fill: parent; leftMargin: 12; rightMargin: 12 } spacing: 10; Text { text: "󰂯"; font.family: Theme.fontFamily; font.pixelSize: 15; color: modelData.connected ? Theme.primary : Theme.fgDim } Text { text: modelData.name; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true } Text { text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim } }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd("bluetoothctl " + (modelData.connected ? "disconnect " : "connect ") + modelData.mac) }
                            }
                        }
                    }

                    // CALENDAR TAB
                    ColumnLayout {
                        visible: root.activeTab === "calendar"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Repeater {
                                model: [-1, 0, 1]
                                delegate: Item {
                                    required property int modelData
                                    Layout.fillWidth: modelData === 0; Layout.preferredWidth: modelData === 0 ? -1 : 30; Layout.preferredHeight: 30
                                    Rectangle { visible: modelData !== 0; anchors.fill: parent; radius: 9; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder; Text { anchors.centerIn: parent; text: modelData < 0 ? "󰅁" : "󰅂"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { const d = new Date(root.calYear, root.calMonth + modelData, 1); root.calYear = d.getFullYear(); root.calMonth = d.getMonth() } } }
                                    Text { visible: modelData === 0; anchors.centerIn: parent; text: root.timeLocale.toString(new Date(root.calYear, root.calMonth, 1), "MMMM yyyy"); font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.fg }
                                }
                            }
                        }
                        GridLayout {
                            Layout.fillWidth: true; columns: 7; rowSpacing: 6; columnSpacing: 4
                            Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]; delegate: Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim } }
                            Repeater {
                                model: { const f = new Date(root.calYear, root.calMonth, 1), off = (f.getDay() + 6) % 7, days = new Date(root.calYear, root.calMonth + 1, 0).getDate(), a = []; for (let i = 0; i < off; i++) a.push(0); for (let d = 1; d <= days; d++) a.push(d); return a }
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool today: modelData > 0 && root.calYear === clock.date.getFullYear() && root.calMonth === clock.date.getMonth() && modelData === clock.date.getDate()
                                    Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 9
                                    color: today ? Theme.primary : (modelData > 0 ? Theme.ccCardBg : "transparent"); border.width: modelData > 0 ? 1 : 0; border.color: today ? Theme.ccActiveBorder : Theme.ccCardBorder
                                    Text { anchors.centerIn: parent; visible: modelData > 0; text: modelData; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: today; color: today ? Theme.fgOnPrimary : Theme.fg }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // NOTIFICATIONS TAB
                    ColumnLayout {
                        visible: root.activeTab === "notifications"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: root.dndOn ? "Do Not Disturb: On" : "Notifications"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; Layout.fillWidth: true }
                            Rectangle { Layout.preferredWidth: 68; Layout.preferredHeight: 26; radius: 8; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder; Text { anchors.centerIn: parent; text: "Clear"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.notifRef) root.notifRef.history = [] } } }
                            TogglePill { active: root.dndOn; activeText: "DND"; inactiveText: "ON"; onToggled: { if (root.notifRef) root.notifRef.dnd = !root.notifRef.dnd; else root.dndOn = !root.dndOn } }
                        }
                        Item {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            Text { anchors.centerIn: parent; visible: !root.notifHistory || root.notifHistory.length === 0; text: "No notifications"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
                            ListView {
                                anchors.fill: parent; clip: true; spacing: 6; model: root.notifHistory
                                delegate: Rectangle {
                                    required property var modelData
                                    width: ListView.view.width; height: 54; radius: 11; color: Theme.ccCardBg; border.width: 1; border.color: Theme.ccCardBorder
                                    ColumnLayout { anchors { fill: parent; margins: 10 } spacing: 2; Text { text: modelData.summary || ""; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true } Text { text: modelData.body || ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim; elide: Text.ElideRight; Layout.fillWidth: true } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

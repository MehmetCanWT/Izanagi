import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property string activeTab: "home"
    property int topOffset: Theme.barHeight + Theme.barMarginTop + 8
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
    property var pendingUntil: ({})
    readonly property string caffeinePidFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/izanagi-caffeine.pid"
    property int cpuPct: 0
    property int ramPct: 0
    property string ramText: ""
    property string diskText: ""
    property int gpuPct: -1
    property double prevCpuTotal: 0
    property double prevCpuIdle: 0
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
        { id: "home", title: "Home", icon: "󰋜", file: "HomeTab.qml" },
        { id: "power", title: "Power", icon: "󰓅", file: "PowerTab.qml" },
        { id: "audio", title: "Audio", icon: "󰕾", file: "AudioTab.qml" },
        { id: "display", title: "Display", icon: "󰍹", file: "DisplayTab.qml" },
        { id: "palette", title: "Palette", icon: "󰏘", file: "PaletteTab.qml" },
        { id: "system", title: "System", icon: "󰘚", file: "SystemTab.qml" },
        { id: "network", title: "WiFi", icon: "󰤨", file: "NetworkTab.qml" },
        { id: "bluetooth", title: "Bluetooth", icon: "󰂯", file: "BluetoothTab.qml" },
        { id: "calendar", title: "Calendar", icon: "󰃭", file: "CalendarTab.qml" },
        { id: "notifications", title: "Notifications", icon: "󰂜", file: "NotificationsTab.qml" }
    ]
    readonly property var activeMeta: tabs.find(t => t.id === activeTab) || tabs[0]
    readonly property string activeTitle: activeMeta.title
    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }
    readonly property var m3Curve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
    readonly property alias nowDate: clock.date

    function loadActiveTab() {
        if (!win.visible && !root.open) {
            tabLoader.setSource("")
            return
        }
        // Resolve from activeTab directly: onActiveTabChanged runs before activeMeta rebinds.
        const meta = tabs.find(t => t.id === root.activeTab) || tabs[0]
        tabLoader.setSource("cc/" + meta.file, { cc: root })
    }

    onOpenChanged: {
        if (open) {
            loadActiveTab()
            postOpenRefresh.restart()
        }
    }
    onActiveTabChanged: {
        if (root.open) loadActiveTab()
    }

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
        if (root.open && root.activeTab === "home" && !mediaProc.running) mediaProc.running = true
        if (root.activeTab === "network") scanWifi()
        else if (root.activeTab === "bluetooth") scanBt()
        else if (root.activeTab === "audio") scanAudio()
        else if (root.activeTab === "system") {
            if (!sysStatsProc.running) sysStatsProc.running = true
            sysInitTimer.restart()
        }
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
    function guardKey(key, ms) {
        const next = Object.assign({}, root.pendingUntil)
        next[key] = Date.now() + (ms || 1500)
        root.pendingUntil = next
    }
    function isGuarded(key) {
        return (root.pendingUntil[key] || 0) > Date.now()
    }
    function setNightLight(on, temp) {
        const t = Math.max(2000, Math.min(6500, Math.round((temp || root.nightTemp) / 50) * 50))
        root.nightLightOn = on; root.nightTemp = t
        root.guardKey("nl", 1500)
        Quickshell.execDetached(on
            ? ["sh", "-c", 't="$1"; if pgrep -x hyprsunset >/dev/null 2>&1 && hyprctl hyprsunset temperature "$t" >/dev/null 2>&1; then exit 0; fi; pkill -x hyprsunset 2>/dev/null || true; setsid -f hyprsunset -t "$t" </dev/null >/dev/null 2>&1', "_", String(t)]
            : ["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"])
    }
    function toggleCaffeine() {
        const next = !root.caffeineOn
        root.caffeineOn = next
        root.guardKey("caf", 2000)
        const pf = root.caffeinePidFile
        Quickshell.execDetached(["sh", "-c", next
            ? 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi; setsid systemd-inhibit --what=idle:sleep --who=Izanagi --why=Caffeine sleep infinity </dev/null >/dev/null 2>&1 & echo $! > "$f"'
            : 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi',
            "_", pf])
    }
    function toggleWifi() {
        const next = !root.wifiRadio
        root.wifiRadio = next
        if (!next) { root.wifiConnected = false; root.wifiSsid = "" }
        root.guardKey("wifi", 2500)
        Quickshell.execDetached(["nmcli", "radio", "wifi", next ? "on" : "off"])
        radioRefreshTimer.restart()
    }
    function toggleBt() {
        const next = !root.btPowered
        root.btPowered = next
        root.guardKey("bt", 2500)
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"])
        radioRefreshTimer.restart()
    }
    function setProfile(p) {
        root.powerProfile = p
        root.guardKey("pp", 2000)
        runCmd(`powerprofilesctl set ${p} 2>/dev/null || true`)
    }
    function cycleProfile() {
        const list = ["power-saver", "balanced", "performance"]
        setProfile(list[(list.indexOf(root.powerProfile) + 1) % list.length])
    }
    function scanWifi() { if (!wifiScanProc.running) { root.wifiScanning = true; wifiScanProc.running = true } }
    function scanBt() { if (!btScanProc.running) { root.btScanning = true; btScanProc.running = true } }
    function scanAudio() { if (!audioDevicesProc.running) audioDevicesProc.running = true }
    function refreshSystem() {
        if (!sysStatsProc.running) sysStatsProc.running = true
        sysInitTimer.restart()
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer { id: sysInitTimer; interval: 450; repeat: false; onTriggered: { if (!sysStatsProc.running) sysStatsProc.running = true } }
    Timer { id: postOpenRefresh; interval: 200; onTriggered: root.refreshAll() }
    Timer { id: delayedRefresh; interval: 220; onTriggered: { root.refreshAll(); root.changed() } }
    Timer { id: radioRefreshTimer; interval: 1200; onTriggered: { root.refreshAll(); root.changed() } }
    // Light idle sync (15s overview only; media/system/audio only poll while open on their tab)
    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!overviewProc.running) overviewProc.running = true
    }
    Timer {
        interval: 2500
        running: root.open
        repeat: true
        onTriggered: {
            if (!overviewProc.running) overviewProc.running = true
            if (root.activeTab === "home" && !mediaProc.running) mediaProc.running = true
            else if (root.activeTab === "system" && !sysStatsProc.running) sysStatsProc.running = true
            else if (root.activeTab === "audio" && !audioDevicesProc.running) audioDevicesProc.running = true
        }
    }

    Process {
        id: overviewProc
        command: ["sh", "-c",
            'echo "HOST:$(uname -n)"; echo "UP:$(uptime -p | sed "s/^up //")"; echo "KRN:$(uname -r)"; ' +
            'echo "VOL:$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"; echo "MIC:$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null)"; ' +
            'echo "BR:$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %)"; echo "NL:$(pgrep -x hyprsunset >/dev/null && echo 1 || echo 0)"; ' +
            'echo "WR:$(nmcli radio wifi 2>/dev/null)"; echo "WS:$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: \'$1=="yes"{sub(/^yes:/,"");print;exit}\')"; ' +
            'echo "BT:$(timeout 1 bluetoothctl show 2>/dev/null | awk \'/Powered:/{print $2;exit}\')"; ' +
            'echo "BAT:$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)"; echo "BST:$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)"; ' +
            'echo "PP:$(powerprofilesctl get 2>/dev/null || echo balanced)"; ' +
            'f="${XDG_RUNTIME_DIR:-/tmp}/izanagi-caffeine.pid"; caf=0; ' +
            'if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); if [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ]; then caf=1; fi; fi; ' +
            'echo "CAF:$caf"; ' +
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
                    else if (k === "NL" && !root.isGuarded("nl")) root.nightLightOn = v === "1"
                    else if (k === "WR" && v && !root.isGuarded("wifi")) root.wifiRadio = v === "enabled"
                    else if (k === "WS" && !root.isGuarded("wifi")) { root.wifiSsid = v; root.wifiConnected = v.length > 0 }
                    else if (k === "BT" && !root.isGuarded("bt")) root.btPowered = v === "yes"
                    else if (k === "BAT") root.batPct = isNaN(parseInt(v, 10)) ? -1 : parseInt(v, 10)
                    else if (k === "BST") root.batStatus = v
                    else if (k === "PP" && v && !root.isGuarded("pp")) root.powerProfile = v
                    else if (k === "CAF" && !root.isGuarded("caf")) root.caffeineOn = v === "1"
                    else if (k === "WP" && v) root.wallpaperPath = v.replace(/^~/, Quickshell.env("HOME"))
                }
            }
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", 'playerctl metadata --format "{{status}}\t{{title}}\t{{artist}}\t{{mpris:artUrl}}\t{{position}}\t{{mpris:length}}" 2>/dev/null || true']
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
                        const p = l.split(":"), tot = parseFloat(p[1]), idle = parseFloat(p[2])
                        if (!isNaN(tot) && !isNaN(idle) && tot > 0) {
                            if (root.prevCpuTotal > 0 && tot > root.prevCpuTotal) {
                                root.cpuPct = Math.max(0, Math.min(100, Math.round(100 * (1 - (idle - root.prevCpuIdle) / (tot - root.prevCpuTotal)))))
                            }
                            root.prevCpuTotal = tot; root.prevCpuIdle = idle
                        }
                    } else if (l.startsWith("MEM:")) {
                        const p = l.split(":"), pct = parseInt(p[1], 10)
                        if (!isNaN(pct)) root.ramPct = Math.max(0, Math.min(100, pct))
                        if (p[2] && p[3]) root.ramText = p[2] + " / " + p[3] + " GB"
                    } else if (l.startsWith("DISK:")) {
                        const d = l.slice(5).trim()
                        if (d.length > 0) root.diskText = d
                    } else if (l.startsWith("GPU:")) {
                        const g = parseInt(l.slice(4), 10)
                        if (!isNaN(g)) root.gpuPct = Math.max(0, Math.min(100, g))
                    }
                }
            }
        }
    }

    PanelWindow {
        id: win
        visible: root.open || card.opacity > 0.01
        onVisibleChanged: if (!visible) tabLoader.setSource("")
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 28
            spread: 1
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(0, 0, 0, (Theme.isDarkPalette ? 0.54 : 0.24) * card.opacity)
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
            border.color: Theme.outlineVariant
            focus: root.open
            opacity: root.open ? 1.0 : 0.0

            transform: Translate {
                id: cardSlide
                y: root.open ? 0 : -10
                Behavior on y { NumberAnimation { duration: root.open ? 200 : 130; easing.type: Easing.BezierSpline; easing.bezierCurve: root.m3Curve } }
            }
            Behavior on opacity { NumberAnimation { duration: root.open ? 160 : 110; easing.type: Easing.OutCubic } }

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
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 16
                                    color: sel ? Theme.fgOnPrimary : Theme.fg
                                }
                                MouseArea {
                                    id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activeTab = modelData.id
                                        if (modelData.id === "network") root.scanWifi()
                                        else if (modelData.id === "bluetooth") root.scanBt()
                                        else if (modelData.id === "audio") root.scanAudio()
                                        else if (modelData.id === "system") root.refreshSystem()
                                        else if (modelData.id === "home" && !mediaProc.running) mediaProc.running = true
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                // Content column (lazy-loaded active tab only)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        spacing: 8
                        Text {
                            text: root.activeTitle
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: Theme.primary
                            Layout.fillWidth: true
                        }
                        Repeater {
                            model: [{ icon: "󰐥", act: "power" }, { icon: "󰅖", act: "close" }]
                            delegate: Rectangle {
                                required property var modelData
                                width: 30; height: 30; radius: 9
                                color: hm.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                                border.width: 1; border.color: Theme.ccCardBorder
                                Behavior on color { ColorAnimation { duration: 100 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    color: Theme.fg
                                }
                                MouseArea {
                                    id: hm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData.act === "close" ? (root.open = false) : (root.activeTab = "power")
                                }
                            }
                        }
                    }

                    Loader {
                        id: tabLoader
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }
}

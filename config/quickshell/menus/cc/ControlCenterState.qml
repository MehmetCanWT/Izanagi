import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "services"

Scope {
    id: state
    property bool open: false
    property string activeTab: "home"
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
    readonly property string caffeinePidFile: Theme.runtimeDir + "/izanagi-caffeine.pid"
    property int cpuPct: 0
    property int ramPct: 0
    property string ramText: ""
    property string diskText: ""
    property int gpuPct: -1
    property var audioSinks: []
    property var audioSources: []
    property string defaultSink: ""
    property string defaultSource: ""
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()

    property int pendingVolSink: -1
    property int pendingVolSrc: -1
    property int pendingBright: -1
    property bool sliderDragging: false

    readonly property alias mediaTitle: mediaBridge.title
    readonly property alias mediaArtist: mediaBridge.artist
    readonly property alias mediaStatus: mediaBridge.status
    readonly property alias mediaArt: mediaBridge.art
    readonly property alias mediaPos: mediaBridge.posText
    readonly property alias mediaLen: mediaBridge.lenText

    signal changed()

    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }
    readonly property alias nowDate: clock.date

    CcOverviewService { id: overviewSvc; target: state }
    CcDeviceScanner { id: deviceScanner; target: state }
    CcSystemMonitor { id: sysMonitor; target: state }
    CcMediaBridge { id: mediaBridge; active: state.open && state.activeTab === "home" }

    function refreshAll() {
        overviewSvc.poll()
        if (state.open && state.activeTab === "home") mediaBridge.syncPos()
        if (state.activeTab === "network") deviceScanner.scanWifi()
        else if (state.activeTab === "bluetooth") deviceScanner.scanBt()
        else if (state.activeTab === "audio") deviceScanner.scanAudio()
        else if (state.activeTab === "system") sysMonitor.refresh()
    }

    function scheduleOpenRefresh() { postOpenRefresh.restart() }
    function mediaCmd(cmd) { mediaBridge.mediaCmd(cmd) }
    function scanWifi() { deviceScanner.scanWifi() }
    function scanBt() { deviceScanner.scanBt() }
    function scanAudio() { deviceScanner.scanAudio() }
    function refreshMedia() { mediaBridge.syncPos() }
    function refreshSystem() { sysMonitor.refresh() }

    function runCmd(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd])
        delayedRefresh.restart()
    }

    function runArgs(argv) {
        Quickshell.execDetached(argv)
        delayedRefresh.restart()
    }

    function guardKey(key, ms) {
        const next = Object.assign({}, state.pendingUntil)
        next[key] = Date.now() + (ms || 1500)
        state.pendingUntil = next
    }

    function isGuarded(key) { return (state.pendingUntil[key] || 0) > Date.now() }

    function setVol(src, pct, immediate) {
        const v = Math.max(0, Math.min(100, Math.round(pct)))
        if (src) {
            state.micPct = v; state.micMuted = false
            state.guardKey("mic", 1400); state.pendingVolSrc = v
            if (immediate) { micApplyTimer.stop(); state.flushMic() }
            else if (!micApplyTimer.running) micApplyTimer.start()
        } else {
            state.volPct = v; state.volMuted = false
            state.guardKey("vol", 1400); state.pendingVolSink = v
            if (immediate) { volApplyTimer.stop(); state.flushVol() }
            else if (!volApplyTimer.running) volApplyTimer.start()
        }
    }

    function flushVol() {
        if (state.pendingVolSink < 0) return
        const v = state.pendingVolSink; state.pendingVolSink = -1
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", (v / 100).toFixed(2)])
        state.changed()
    }

    function flushMic() {
        if (state.pendingVolSrc < 0) return
        const v = state.pendingVolSrc; state.pendingVolSrc = -1
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "0"])
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", (v / 100).toFixed(2)])
    }

    function flushBright() {
        if (state.pendingBright < 0) return
        const v = state.pendingBright; state.pendingBright = -1
        Quickshell.execDetached(["brightnessctl", "-q", "set", v + "%"])
        state.changed()
    }

    function setBrightness(pct, immediate) {
        const v = Math.max(1, Math.min(100, Math.round(pct)))
        state.brightPct = v
        state.guardKey("br", 1400); state.pendingBright = v
        if (immediate) { brightApplyTimer.stop(); state.flushBright() }
        else if (!brightApplyTimer.running) brightApplyTimer.start()
    }

    function setNightLight(on, temp) {
        const t = Math.max(2000, Math.min(6500, Math.round((temp || state.nightTemp) / 50) * 50))
        state.nightLightOn = on; state.nightTemp = t; state.guardKey("nl", 1500)
        Quickshell.execDetached(on
            ? ["sh", "-c", 't="$1"; if pgrep -x hyprsunset >/dev/null 2>&1 && hyprctl hyprsunset temperature "$t" >/dev/null 2>&1; then exit 0; fi; pkill -x hyprsunset 2>/dev/null || true; setsid -f hyprsunset -t "$t" </dev/null >/dev/null 2>&1', "_", String(t)]
            : ["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"])
    }

    function toggleCaffeine() {
        const next = !state.caffeineOn
        state.caffeineOn = next; state.guardKey("caf", 2000)
        Quickshell.execDetached(["sh", "-c", next
            ? 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi; setsid systemd-inhibit --what=idle:sleep --who=Izanagi --why=Caffeine sleep infinity </dev/null >/dev/null 2>&1 & echo $! > "$f"'
            : 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi',
            "_", state.caffeinePidFile])
    }

    function toggleWifi() {
        const next = !state.wifiRadio
        state.wifiRadio = next
        if (!next) { state.wifiConnected = false; state.wifiSsid = "" }
        state.guardKey("wifi", 2500)
        Quickshell.execDetached(["nmcli", "radio", "wifi", next ? "on" : "off"])
        radioRefreshTimer.restart()
    }

    function toggleBt() {
        const next = !state.btPowered
        state.btPowered = next; state.guardKey("bt", 2500)
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"])
        radioRefreshTimer.restart()
    }

    function setProfile(p) {
        state.powerProfile = p; state.guardKey("pp", 2000)
        runArgs(["powerprofilesctl", "set", p])
    }

    function cycleProfile() {
        const list = ["power-saver", "balanced", "performance"]
        setProfile(list[(list.indexOf(state.powerProfile) + 1) % list.length])
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer { id: volApplyTimer; interval: 60; repeat: false; onTriggered: state.flushVol() }
    Timer { id: micApplyTimer; interval: 60; repeat: false; onTriggered: state.flushMic() }
    Timer { id: brightApplyTimer; interval: 55; repeat: false; onTriggered: state.flushBright() }
    Timer { id: postOpenRefresh; interval: 200; onTriggered: state.refreshAll() }
    Timer { id: delayedRefresh; interval: 220; onTriggered: { state.refreshAll(); state.changed() } }
    Timer { id: radioRefreshTimer; interval: 1200; onTriggered: { state.refreshAll(); state.changed() } }

    Timer {
        interval: 15000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: overviewSvc.poll()
    }

    Timer {
        interval: 2500; running: state.open; repeat: true
        onTriggered: {
            overviewSvc.poll()
            if (state.activeTab === "system") sysMonitor.poll()
            else if (state.activeTab === "audio") deviceScanner.scanAudio()
        }
    }
}

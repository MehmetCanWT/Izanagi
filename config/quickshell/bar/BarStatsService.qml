import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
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
    property bool recordingOn: false
    property bool micActive: false
    property bool pendingFastRefresh: false

    readonly property alias nowDate: clock.date
    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }

    function refreshFastStats() {
        if (fastStatsProc.running) svc.pendingFastRefresh = true
        else fastStatsProc.running = true
    }

    function refreshStats() {
        svc.refreshFastStats()
        if (!statsProc.running) statsProc.running = true
    }

    function scheduleFastRefresh() { fastRefreshTimer.restart() }
    function scheduleSlowRefresh() { slowRefreshTimer.restart() }

    function runAction(cmd, refreshSlow) {
        Quickshell.execDetached(["sh", "-c", cmd])
        fastRefreshTimer.restart()
        if (refreshSlow) slowRefreshTimer.restart()
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: svc.refreshFastStats() }
    Timer { interval: 6000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!statsProc.running) statsProc.running = true }
    Timer { id: fastRefreshTimer; interval: 80; repeat: false; onTriggered: svc.refreshFastStats() }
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
                    svc.volMuted = volLine.indexOf("[MUTED]") !== -1
                    const m = volLine.match(/Volume:\s*([0-9.]+)/)
                    if (m) svc.volPct = Math.round(parseFloat(m[1]) * 100)
                }
                const b = parseInt((lines[1] || "").trim(), 10)
                if (!isNaN(b)) svc.brightPct = b
                svc.recordingOn = (lines[2] || "").trim() === "1"
                svc.micActive = (lines[3] || "").trim() === "1"
                const cu = parseFloat(lines[4] || "0") || 0
                const ct = parseFloat(lines[5] || "0") || 0
                if (svc.prevCpuTot > 0 && ct > svc.prevCpuTot) {
                    svc.cpuPct = Math.max(0, Math.min(100, Math.round((cu - svc.prevCpuUsed) * 100 / (ct - svc.prevCpuTot))))
                }
                svc.prevCpuUsed = cu; svc.prevCpuTot = ct
                const t = parseInt((lines[6] || "").trim(), 10)
                if (!isNaN(t) && t > 0) svc.cpuTemp = t
            }
        }
        onExited: {
            if (svc.pendingFastRefresh) {
                svc.pendingFastRefresh = false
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
                if (radio.length > 0) svc.wifiRadio = radio === "enabled"
                svc.wifiOn = (lines[1] || "").trim().length > 0
                svc.btOn = (lines[2] || "").trim() === "yes"
                const bc = parseInt((lines[3] || "").trim(), 10)
                svc.batPct = isNaN(bc) ? -1 : bc
                const st = (lines[4] || "").trim()
                svc.batCharging = (st === "Charging" || st === "Full")
            }
        }
    }
}

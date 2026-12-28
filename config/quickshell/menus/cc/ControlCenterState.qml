import QtQuick
import Quickshell
import Quickshell.Io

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

    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }
    readonly property alias nowDate: clock.date

    function fmtSecs(sec) {
        const s = Math.max(0, Math.floor(sec || 0))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    function refreshAll() {
        if (!overviewProc.running) overviewProc.running = true
        if (state.open && state.activeTab === "home" && !mediaProc.running) mediaProc.running = true
        if (state.activeTab === "network") scanWifi()
        else if (state.activeTab === "bluetooth") scanBt()
        else if (state.activeTab === "audio") scanAudio()
        else if (state.activeTab === "system") refreshSystem()
    }

    function scheduleOpenRefresh() { postOpenRefresh.restart() }

    function runCmd(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd])
        delayedRefresh.restart()
    }

    property int pendingVolSink: -1
    property int pendingVolSrc: -1
    property int pendingBright: -1
    property bool sliderDragging: false

    function setVol(src, pct, immediate) {
        const v = Math.max(0, Math.min(100, Math.round(pct)))
        if (src) {
            state.micPct = v
            state.micMuted = false
            state.guardKey("mic", 1400)
            state.pendingVolSrc = v
            if (immediate) { micApplyTimer.stop(); state.flushMic() }
            else if (!micApplyTimer.running) micApplyTimer.start()
        } else {
            state.volPct = v
            state.volMuted = false
            state.guardKey("vol", 1400)
            state.pendingVolSink = v
            if (immediate) { volApplyTimer.stop(); state.flushVol() }
            else if (!volApplyTimer.running) volApplyTimer.start()
        }
    }

    function flushVol() {
        if (state.pendingVolSink < 0) return
        const v = state.pendingVolSink
        state.pendingVolSink = -1
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", (v / 100).toFixed(2)])
        state.changed()
    }

    function flushMic() {
        if (state.pendingVolSrc < 0) return
        const v = state.pendingVolSrc
        state.pendingVolSrc = -1
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "0"])
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", (v / 100).toFixed(2)])
    }

    function flushBright() {
        if (state.pendingBright < 0) return
        const v = state.pendingBright
        state.pendingBright = -1
        Quickshell.execDetached(["brightnessctl", "-q", "set", v + "%"])
        state.changed()
    }

    function setBrightness(pct, immediate) {
        const v = Math.max(1, Math.min(100, Math.round(pct)))
        state.brightPct = v
        state.guardKey("br", 1400)
        state.pendingBright = v
        if (immediate) { brightApplyTimer.stop(); state.flushBright() }
        else if (!brightApplyTimer.running) brightApplyTimer.start()
    }

    function guardKey(key, ms) {
        const next = Object.assign({}, state.pendingUntil)
        next[key] = Date.now() + (ms || 1500)
        state.pendingUntil = next
    }

    function isGuarded(key) {
        return (state.pendingUntil[key] || 0) > Date.now()
    }

    function setNightLight(on, temp) {
        const t = Math.max(2000, Math.min(6500, Math.round((temp || state.nightTemp) / 50) * 50))
        state.nightLightOn = on
        state.nightTemp = t
        state.guardKey("nl", 1500)
        Quickshell.execDetached(on
            ? ["sh", "-c", 't="$1"; if pgrep -x hyprsunset >/dev/null 2>&1 && hyprctl hyprsunset temperature "$t" >/dev/null 2>&1; then exit 0; fi; pkill -x hyprsunset 2>/dev/null || true; setsid -f hyprsunset -t "$t" </dev/null >/dev/null 2>&1', "_", String(t)]
            : ["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"])
    }

    function toggleCaffeine() {
        const next = !state.caffeineOn
        state.caffeineOn = next
        state.guardKey("caf", 2000)
        const pf = state.caffeinePidFile
        Quickshell.execDetached(["sh", "-c", next
            ? 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi; setsid systemd-inhibit --what=idle:sleep --who=Izanagi --why=Caffeine sleep infinity </dev/null >/dev/null 2>&1 & echo $! > "$f"'
            : 'f="$1"; if [ -f "$f" ]; then p=$(cat "$f" 2>/dev/null); [ -n "$p" ] && [ "$(ps -p "$p" -o comm= 2>/dev/null)" = "systemd-inhibit" ] && kill "$p" 2>/dev/null || true; rm -f "$f"; fi',
            "_", pf])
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
        state.btPowered = next
        state.guardKey("bt", 2500)
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"])
        radioRefreshTimer.restart()
    }

    function setProfile(p) {
        state.powerProfile = p
        state.guardKey("pp", 2000)
        runCmd(`powerprofilesctl set ${p} 2>/dev/null || true`)
    }

    function cycleProfile() {
        const list = ["power-saver", "balanced", "performance"]
        setProfile(list[(list.indexOf(state.powerProfile) + 1) % list.length])
    }

    function scanWifi() { if (!wifiScanProc.running) { state.wifiScanning = true; wifiScanProc.running = true } }
    function scanBt() { if (!btScanProc.running) { state.btScanning = true; btScanProc.running = true } }
    function scanAudio() { if (!audioDevicesProc.running) audioDevicesProc.running = true }
    function refreshMedia() { if (!mediaProc.running) mediaProc.running = true }
    function refreshSystem() {
        if (!sysStatsProc.running) sysStatsProc.running = true
        sysInitTimer.restart()
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer {
        id: volApplyTimer
        interval: 60
        repeat: false
        onTriggered: state.flushVol()
    }
    Timer {
        id: micApplyTimer
        interval: 60
        repeat: false
        onTriggered: state.flushMic()
    }
    Timer {
        id: brightApplyTimer
        interval: 55
        repeat: false
        onTriggered: state.flushBright()
    }
    Timer { id: sysInitTimer; interval: 450; repeat: false; onTriggered: { if (!sysStatsProc.running) sysStatsProc.running = true } }
    Timer { id: postOpenRefresh; interval: 200; onTriggered: state.refreshAll() }
    Timer { id: delayedRefresh; interval: 220; onTriggered: { state.refreshAll(); state.changed() } }
    Timer { id: radioRefreshTimer; interval: 1200; onTriggered: { state.refreshAll(); state.changed() } }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!overviewProc.running) overviewProc.running = true
    }

    Timer {
        interval: 2500
        running: state.open
        repeat: true
        onTriggered: {
            if (!overviewProc.running) overviewProc.running = true
            if (state.activeTab === "home" && !mediaProc.running) mediaProc.running = true
            else if (state.activeTab === "system" && !sysStatsProc.running) sysStatsProc.running = true
            else if (state.activeTab === "audio" && !audioDevicesProc.running) audioDevicesProc.running = true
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
                    if (k === "HOST") state.hostName = v
                    else if (k === "UP") state.uptimeText = v
                    else if (k === "KRN") state.kernelText = v
                    else if (k === "VOL" && !state.isGuarded("vol")) { state.volMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) state.volPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "MIC" && !state.isGuarded("mic")) { state.micMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) state.micPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "BR" && !state.isGuarded("br") && !isNaN(parseInt(v, 10))) state.brightPct = parseInt(v, 10)
                    else if (k === "NL" && !state.isGuarded("nl")) state.nightLightOn = v === "1"
                    else if (k === "WR" && v && !state.isGuarded("wifi")) state.wifiRadio = v === "enabled"
                    else if (k === "WS" && !state.isGuarded("wifi")) { state.wifiSsid = v; state.wifiConnected = v.length > 0 }
                    else if (k === "BT" && !state.isGuarded("bt")) state.btPowered = v === "yes"
                    else if (k === "BAT") state.batPct = isNaN(parseInt(v, 10)) ? -1 : parseInt(v, 10)
                    else if (k === "BST") state.batStatus = v
                    else if (k === "PP" && v && !state.isGuarded("pp")) state.powerProfile = v
                    else if (k === "CAF" && !state.isGuarded("caf")) state.caffeineOn = v === "1"
                    else if (k === "WP" && v) state.wallpaperPath = v.replace(/^~/, Quickshell.env("HOME"))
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
                if (!raw) { state.mediaStatus = state.mediaTitle = state.mediaArtist = state.mediaArt = ""; return }
                const p = raw.split("\t")
                state.mediaStatus = p[0] || ""; state.mediaTitle = p[1] || ""; state.mediaArtist = p[2] || ""; state.mediaArt = p[3] || ""
                state.mediaPos = state.fmtSecs((parseInt(p[4], 10) || 0) / 1e6)
                state.mediaLen = state.fmtSecs((parseInt(p[5], 10) || 0) / 1e6)
            }
        }
    }

    Process {
        id: wifiScanProc
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | head -n 20"]
        stdout: StdioCollector {
            onStreamFinished: {
                state.wifiScanning = false
                const seen = {}, out = []
                for (const l of this.text.split("\n")) {
                    const p = l.trim().split(":"); if (p.length < 3 || !p[1] || seen[p[1]]) continue
                    seen[p[1]] = true
                    out.push({ active: p[0] === "*", ssid: p[1], signal: parseInt(p[2], 10) || 0, sec: p[3] || "" })
                }
                state.wifiList = out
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
                state.btScanning = false
                state.btList = this.text.split("\n").map(l => l.trim()).filter(Boolean).map(l => {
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
                    state.defaultSink = d.defaultSink || ""
                    state.defaultSource = d.defaultSource || ""
                    state.audioSinks = d.sinks || []
                    state.audioSources = d.sources || []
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
            "nv_rst=''; for d in /sys/class/drm/card[0-9]/device; do [ \"$(cat \"$d/vendor\" 2>/dev/null)\" = \"0x10de\" ] && nv_rst=$(cat \"$d/power/runtime_status\" 2>/dev/null) && break; done; " +
            "if [ \"$nv_rst\" != \"suspended\" ] && command -v nvidia-smi >/dev/null 2>&1; then g=$(timeout 1 nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' '); [ -n \"$g\" ] && printf 'GPU:%s\\n' \"$g\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const l of this.text.split("\n").map(x => x.trim())) {
                    if (l.startsWith("CPU:")) {
                        const p = l.split(":"), tot = parseFloat(p[1]), idle = parseFloat(p[2])
                        if (!isNaN(tot) && !isNaN(idle) && tot > 0) {
                            if (state.prevCpuTotal > 0 && tot > state.prevCpuTotal) {
                                state.cpuPct = Math.max(0, Math.min(100, Math.round(100 * (1 - (idle - state.prevCpuIdle) / (tot - state.prevCpuTotal)))))
                            }
                            state.prevCpuTotal = tot; state.prevCpuIdle = idle
                        }
                    } else if (l.startsWith("MEM:")) {
                        const p = l.split(":"), pct = parseInt(p[1], 10)
                        if (!isNaN(pct)) state.ramPct = Math.max(0, Math.min(100, pct))
                        if (p[2] && p[3]) state.ramText = p[2] + " / " + p[3] + " GB"
                    } else if (l.startsWith("DISK:")) {
                        const d = l.slice(5).trim()
                        if (d.length > 0) state.diskText = d
                    } else if (l.startsWith("GPU:")) {
                        const g = parseInt(l.slice(4), 10)
                        if (!isNaN(g)) state.gpuPct = Math.max(0, Math.min(100, g))
                    }
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
    required property var target

    function poll() {
        if (!overviewProc.running) overviewProc.running = true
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
                const st = svc.target
                if (!st) return
                for (const line of this.text.split("\n")) {
                    const i = line.indexOf(":"); if (i < 0) continue
                    const k = line.slice(0, i), v = line.slice(i + 1).trim()
                    if (k === "HOST") st.hostName = v
                    else if (k === "UP") st.uptimeText = v
                    else if (k === "KRN") st.kernelText = v
                    else if (k === "VOL" && !st.isGuarded("vol")) { st.volMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) st.volPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "MIC" && !st.isGuarded("mic")) { st.micMuted = v.includes("[MUTED]"); const m = v.match(/Volume:\s*([0-9.]+)/); if (m) st.micPct = Math.round(parseFloat(m[1]) * 100) }
                    else if (k === "BR" && !st.isGuarded("br") && !isNaN(parseInt(v, 10))) st.brightPct = parseInt(v, 10)
                    else if (k === "NL" && !st.isGuarded("nl")) st.nightLightOn = v === "1"
                    else if (k === "WR" && v && !st.isGuarded("wifi")) st.wifiRadio = v === "enabled"
                    else if (k === "WS" && !st.isGuarded("wifi")) { st.wifiSsid = v.replace(/\\:/g, ":"); st.wifiConnected = st.wifiSsid.length > 0 }
                    else if (k === "BT" && !st.isGuarded("bt")) st.btPowered = v === "yes"
                    else if (k === "BAT") st.batPct = isNaN(parseInt(v, 10)) ? -1 : parseInt(v, 10)
                    else if (k === "BST") st.batStatus = v
                    else if (k === "PP" && v && !st.isGuarded("pp")) st.powerProfile = v
                    else if (k === "CAF" && !st.isGuarded("caf")) st.caffeineOn = v === "1"
                    else if (k === "WP" && v) st.wallpaperPath = v.replace(/^~/, Quickshell.env("HOME"))
                }
            }
        }
    }
}

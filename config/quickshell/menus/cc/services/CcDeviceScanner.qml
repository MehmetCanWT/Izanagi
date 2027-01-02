import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
    required property var target

    function splitNmcliTerse(line) {
        const out = []
        let cur = ""
        for (let i = 0; i < line.length; i++) {
            const ch = line[i]
            if (ch === "\\" && i + 1 < line.length) {
                cur += line[++i]
            } else if (ch === ":") {
                out.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        out.push(cur)
        return out
    }

    function scanWifi() {
        if (!wifiScanProc.running) {
            svc.target.wifiScanning = true
            wifiScanProc.running = true
        }
    }

    function scanBt() {
        if (!btScanProc.running) {
            svc.target.btScanning = true
            btScanProc.running = true
        }
    }

    function scanAudio() {
        if (!audioDevicesProc.running) audioDevicesProc.running = true
    }

    Process {
        id: wifiScanProc
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | head -n 20"]
        stdout: StdioCollector {
            onStreamFinished: {
                svc.target.wifiScanning = false
                const seen = ({}), out = []
                for (const l of this.text.split("\n")) {
                    const trimmed = l.trim()
                    if (!trimmed) continue
                    const p = svc.splitNmcliTerse(trimmed)
                    if (p.length < 3 || !p[1] || seen[p[1]]) continue
                    seen[p[1]] = true
                    out.push({ active: p[0] === "*", ssid: p[1], signal: parseInt(p[2], 10) || 0, sec: p[3] || "" })
                }
                svc.target.wifiList = out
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
                svc.target.btScanning = false
                svc.target.btList = this.text.split("\n").map(l => l.trim()).filter(Boolean).map(l => {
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
                    svc.target.defaultSink = d.defaultSink || ""
                    svc.target.defaultSource = d.defaultSource || ""
                    svc.target.audioSinks = d.sinks || []
                    svc.target.audioSources = d.sources || []
                } catch (e) {}
            }
        }
    }
}

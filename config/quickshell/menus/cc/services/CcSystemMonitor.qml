import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
    required property var target
    property double prevCpuTotal: 0
    property double prevCpuIdle: 0

    function refresh() {
        if (!sysStatsProc.running) sysStatsProc.running = true
        sysInitTimer.restart()
    }

    function poll() {
        if (!sysStatsProc.running) sysStatsProc.running = true
    }

    Timer { id: sysInitTimer; interval: 450; repeat: false; onTriggered: svc.poll() }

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
                const st = svc.target
                if (!st) return
                for (const l of this.text.split("\n").map(x => x.trim())) {
                    if (l.startsWith("CPU:")) {
                        const p = l.split(":"), tot = parseFloat(p[1]), idle = parseFloat(p[2])
                        if (!isNaN(tot) && !isNaN(idle) && tot > 0) {
                            if (svc.prevCpuTotal > 0 && tot > svc.prevCpuTotal) {
                                st.cpuPct = Math.max(0, Math.min(100, Math.round(100 * (1 - (idle - svc.prevCpuIdle) / (tot - svc.prevCpuTotal)))))
                            }
                            svc.prevCpuTotal = tot; svc.prevCpuIdle = idle
                        }
                    } else if (l.startsWith("MEM:")) {
                        const p = l.split(":"), pct = parseInt(p[1], 10)
                        if (!isNaN(pct)) st.ramPct = Math.max(0, Math.min(100, pct))
                        if (p[2] && p[3]) st.ramText = p[2] + " / " + p[3] + " GB"
                    } else if (l.startsWith("DISK:")) {
                        const d = l.slice(5).trim()
                        if (d.length > 0) st.diskText = d
                    } else if (l.startsWith("GPU:")) {
                        const g = parseInt(l.slice(4), 10)
                        if (!isNaN(g)) st.gpuPct = Math.max(0, Math.min(100, g))
                    }
                }
            }
        }
    }
}

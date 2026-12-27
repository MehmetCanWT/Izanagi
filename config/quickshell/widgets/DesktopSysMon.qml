import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property int cpuPct: 0
    property int cpuTempC: 0
    property double prevCpuUsed: 0
    property double prevCpuTot: 0
    property int gpuPct: 0
    property int gpuTempC: 0
    property string gpuState: "none"
    property int ramPct: 0
    property string ramText: "0.0G"

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!sysProc.running) sysProc.running = true
        }
    }

    Timer {
        id: initDeltaTimer
        interval: 450
        running: true
        repeat: false
        onTriggered: {
            if (!sysProc.running) sysProc.running = true
        }
    }

    Process {
        id: sysProc
        command: [
            "sh", "-c",
            "read -r _ u n s id io irq sirq st _ < /proc/stat; " +
            "cpu_u=$((u + n + s + irq + sirq + st)); " +
            "cpu_t=$((cpu_u + id + io)); " +
            "cpu_tmp=0; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  nm=$(cat \"$h/name\" 2>/dev/null); " +
            "  case \"$nm\" in coretemp|k10temp|zenpower|cpu_thermal) " +
            "    v=$(cat \"$h/temp1_input\" 2>/dev/null); " +
            "    if [ -n \"$v\" ]; then cpu_tmp=$((v / 1000)); break; fi ;; " +
            "  esac; " +
            "done; " +
            "if [ \"$cpu_tmp\" -eq 0 ]; then " +
            "  for z in /sys/class/thermal/thermal_zone*; do " +
            "    if [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"x86_pkg_temp\" ]; then " +
            "      v=$(cat \"$z/temp\" 2>/dev/null); cpu_tmp=$(( ${v:-0} / 1000 )); break; " +
            "    fi; " +
            "  done; " +
            "fi; " +
            "if [ \"$cpu_tmp\" -eq 0 ]; then " +
            "  v=$(cat /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | sort -nr | head -n1); " +
            "  cpu_tmp=$(( ${v:-0} / 1000 )); " +
            "fi; " +
            "gpu_st=none; gpu_u=0; gpu_tmp=0; " +
            "nv_rst=''; " +
            "for d in /sys/class/drm/card[0-9]/device; do " +
            "  if [ \"$(cat \"$d/vendor\" 2>/dev/null)\" = \"0x10de\" ]; then " +
            "    nv_rst=$(cat \"$d/power/runtime_status\" 2>/dev/null); break; " +
            "  fi; " +
            "done; " +
            "if command -v nvidia-smi >/dev/null 2>&1; then " +
            "  if [ \"$nv_rst\" = \"suspended\" ]; then " +
            "    gpu_st=idle; " +
            "  else " +
            "    nv=$(timeout 1 nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); " +
            "    if [ -n \"$nv\" ]; then " +
            "      gpu_st=active; " +
            "      gpu_u=$(printf '%s' \"$nv\" | awk -F',' '{printf \"%d\", $1+0}'); " +
            "      gpu_tmp=$(printf '%s' \"$nv\" | awk -F',' '{printf \"%d\", $2+0.5}'); " +
            "    fi; " +
            "  fi; " +
            "fi; " +
            "if [ \"$gpu_st\" = \"none\" ]; then " +
            "  for d in /sys/class/drm/card[0-9]/device; do " +
            "    if [ -r \"$d/gpu_busy_percent\" ]; then " +
            "      gpu_st=active; gpu_u=$(cat \"$d/gpu_busy_percent\" 2>/dev/null); " +
            "      gt=$(cat \"$d\"/hwmon/hwmon*/temp1_input 2>/dev/null | head -n1); " +
            "      gpu_tmp=$(( ${gt:-0} / 1000 )); break; " +
            "    fi; " +
            "  done; " +
            "fi; " +
            "set -- $(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{print t, a}' /proc/meminfo 2>/dev/null); " +
            "mem_tot=${1:-0}; mem_avail=${2:-0}; " +
            "ram_pct=$(( mem_tot > 0 ? (mem_tot - mem_avail) * 100 / mem_tot : 0 )); " +
            "ram_gb=$(awk -v u=$((mem_tot - mem_avail)) 'BEGIN{printf \"%.1fG\", u/1048576}'); " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n' \"$cpu_u\" \"$cpu_t\" \"$cpu_tmp\" \"$gpu_st\" \"$gpu_u\" \"$gpu_tmp\" \"$ram_pct\" \"$ram_gb\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                if (lines.length < 8) return

                const u = parseFloat(lines[0])
                const t = parseFloat(lines[1])
                if (!isNaN(u) && !isNaN(t) && t > 0) {
                    if (root.prevCpuTot > 0 && t > root.prevCpuTot) {
                        root.cpuPct = Math.max(0, Math.min(100, Math.round(((u - root.prevCpuUsed) * 100) / (t - root.prevCpuTot))))
                    }
                    root.prevCpuUsed = u
                    root.prevCpuTot = t
                }

                const ctmp = parseInt((lines[2] || "").trim(), 10)
                if (!isNaN(ctmp) && ctmp > 0) root.cpuTempC = ctmp

                const gst = (lines[3] || "").trim()
                if (gst === "idle" || gst === "active") {
                    root.gpuState = gst
                    if (gst === "active") {
                        const gu = parseInt((lines[4] || "").trim(), 10)
                        const gtmp = parseInt((lines[5] || "").trim(), 10)
                        if (!isNaN(gu)) root.gpuPct = Math.max(0, Math.min(100, gu))
                        if (!isNaN(gtmp) && gtmp > 0) root.gpuTempC = gtmp
                    }
                } else if (root.gpuState === "none" && gst === "none") {
                    root.gpuState = "none"
                }

                const rp = parseInt((lines[6] || "").trim(), 10)
                if (!isNaN(rp)) root.ramPct = Math.max(0, Math.min(100, rp))
                const rt = (lines[7] || "").trim()
                if (rt.length > 0 && rt !== "0.0G") root.ramText = rt
            }
        }
    }

    PanelWindow {
        anchors {
            bottom: true
            left: true
        }
        margins {
            bottom: 28
            left: 28
        }
        implicitWidth: 310
        implicitHeight: col.implicitHeight + 20
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        Rectangle {
            anchors.fill: parent
            color: "transparent"

            ColumnLayout {
                id: col
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 10
                }
                spacing: 11

                // CPU
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "  CPU"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fg; style: Text.Outline; styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"; Layout.fillWidth: true }
                        Text { text: root.cpuPct + "%"; font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.isDarkPalette ? "#ffffff" : Theme.fg; style: Text.Outline; styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff" }
                        Text {
                            visible: root.cpuTempC > 0
                            text: root.cpuTempC + "°C"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                            color: root.cpuTempC >= 85 ? Theme.error : Theme.primary
                            style: Text.Outline
                            styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: Theme.glassTrackBg
                        Rectangle {
                            width: parent.width * (Math.min(100, root.cpuPct) / 100)
                            height: parent.height; radius: 4; color: Theme.primary
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                // GPU
                ColumnLayout {
                    visible: root.gpuState !== "none"
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "󰢮  GPU"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fg; style: Text.Outline; styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"; Layout.fillWidth: true }
                        Text {
                            text: root.gpuState === "idle" ? "Sleep" : (root.gpuPct + "%")
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                            color: root.gpuState === "idle" ? Theme.fgDim : (Theme.isDarkPalette ? "#ffffff" : Theme.fg)
                            style: Text.Outline
                            styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"
                        }
                        Text {
                            visible: root.gpuState === "active" && root.gpuTempC > 0
                            text: root.gpuTempC + "°C"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                            color: root.gpuTempC >= 85 ? Theme.error : Theme.secondary
                            style: Text.Outline
                            styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: Theme.glassTrackBg
                        Rectangle {
                            width: parent.width * (Math.min(100, root.gpuState === "idle" ? 0 : root.gpuPct) / 100)
                            height: parent.height; radius: 4; color: Theme.secondary
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                // RAM
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "  RAM"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fg; style: Text.Outline; styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff"; Layout.fillWidth: true }
                        Text { text: root.ramText + " (" + root.ramPct + "%)"; font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.isDarkPalette ? "#ffffff" : Theme.fg; style: Text.Outline; styleColor: Theme.isDarkPalette ? "#aa000000" : "#55ffffff" }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: Theme.glassTrackBg
                        Rectangle {
                            width: parent.width * (Math.min(100, root.ramPct) / 100)
                            height: parent.height; radius: 4; color: Theme.tertiary
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }
    }
}

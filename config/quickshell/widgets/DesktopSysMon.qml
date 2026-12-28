import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: root

    SysMonService { id: svc }

    PanelWindow {
        anchors { bottom: true; left: true }
        margins { bottom: 26; left: 28 }
        implicitWidth: 300
        implicitHeight: col.implicitHeight + 12
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 4; rightMargin: 4 }
            spacing: 12

            SysMonRow {
                icon: ""
                label: "CPU"
                valueText: svc.cpuPct + "%"
                extraText: svc.cpuTempC > 0 ? (svc.cpuTempC + "°C") : ""
                extraColor: svc.cpuTempC >= 85 ? Theme.error : Theme.primary
                percent: svc.cpuPct
                barColor: Theme.primary
            }

            SysMonRow {
                visible: svc.gpuState !== "none"
                icon: "󰢮"
                label: "GPU"
                valueText: svc.gpuState === "idle" ? "Sleep" : (svc.gpuPct + "%")
                valueColor: svc.gpuState === "idle" ? Theme.fgDim : (Theme.isDarkPalette ? "#ffffff" : Theme.fg)
                extraText: (svc.gpuState === "active" && svc.gpuTempC > 0) ? (svc.gpuTempC + "°C") : ""
                extraColor: svc.gpuTempC >= 85 ? Theme.error : Theme.secondary
                percent: svc.gpuState === "idle" ? 0 : svc.gpuPct
                barColor: Theme.secondary
            }

            SysMonRow {
                icon: ""
                label: "RAM"
                valueText: svc.ramText + " (" + svc.ramPct + "%)"
                percent: svc.ramPct
                barColor: Theme.tertiary
            }
        }
    }
}

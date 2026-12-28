import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    readonly property real diskPct: {
        const m = String(root.cc.diskText || "").match(/\((\d+)%\)/)
        return m ? Math.max(0, Math.min(100, parseInt(m[1], 10))) : 0
    }

    component StatCard: SurfaceCard {
        property string label: ""
        property string valueText: ""
        property real percent: 0
        property color barColor: Theme.primary

        padH: Theme.padMd + 2
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            Text {
                text: label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
            Text {
                text: valueText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                color: Theme.fgDim
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 7
            radius: 4
            color: Theme.sliderTrack
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, percent / 100))
                height: parent.height
                radius: 4
                color: barColor
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            }
        }
    }

    StatCard {
        label: "CPU"
        valueText: root.cc.cpuPct + "%"
        percent: root.cc.cpuPct
        barColor: Theme.primary
    }

    StatCard {
        label: "RAM"
        valueText: root.cc.ramText || (root.cc.ramPct + "%")
        percent: root.cc.ramPct
        barColor: Theme.secondary
    }

    StatCard {
        label: "GPU"
        valueText: root.cc.gpuPct >= 0 ? (root.cc.gpuPct + "%") : "N/A"
        percent: Math.max(0, root.cc.gpuPct)
        barColor: Theme.tertiary
    }

    StatCard {
        label: "Disk (/)"
        valueText: root.cc.diskText || "—"
        percent: root.diskPct
        barColor: Theme.primary
    }
}

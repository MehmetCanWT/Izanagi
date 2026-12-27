import QtQuick
import QtQuick.Layouts
import "../.."

ColumnLayout {
    id: root
    required property var cc
    spacing: 10

    component StatCard: Rectangle {
        property string label: ""
        property string valueText: ""
        property real percent: 0
        property color barColor: Theme.primary

        Layout.fillWidth: true
        Layout.preferredHeight: 72
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text { text: label; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                Text { text: valueText; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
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

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 62
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        RowLayout {
            anchors { fill: parent; margins: 14 }
            Text { text: "Disk (/)"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
            Text { text: root.cc.diskText || "—"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
        }
    }

    Item { Layout.fillHeight: true }
}

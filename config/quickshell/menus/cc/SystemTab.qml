import QtQuick
import QtQuick.Layouts
import "../.."

ColumnLayout {
    required property var cc
    spacing: 10

    Repeater {
        model: [
            { l: "CPU", v: cc.cpuPct + "%", p: cc.cpuPct, c: Theme.primary },
            { l: "RAM", v: cc.ramText || cc.ramPct + "%", p: cc.ramPct, c: Theme.secondary },
            { l: "GPU", v: cc.gpuPct >= 0 ? cc.gpuPct + "%" : "N/A", p: Math.max(0, cc.gpuPct), c: Theme.tertiary }
        ]
        delegate: Rectangle {
            required property var modelData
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
                    Text { text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                    Text { text: modelData.v; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 7
                    radius: 4
                    color: Theme.sliderTrack
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, modelData.p / 100))
                        height: parent.height
                        radius: 4
                        color: modelData.c
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                }
            }
        }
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
            Text { text: cc.diskText || "—"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
        }
    }

    Item { Layout.fillHeight: true }
}

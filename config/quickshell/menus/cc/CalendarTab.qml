import QtQuick
import QtQuick.Layouts
import "../.."

ColumnLayout {
    required property var cc
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        Repeater {
            model: [-1, 0, 1]
            delegate: Item {
                required property int modelData
                Layout.fillWidth: modelData === 0
                Layout.preferredWidth: modelData === 0 ? -1 : 30
                Layout.preferredHeight: 30

                Rectangle {
                    visible: modelData !== 0
                    anchors.fill: parent
                    radius: 9
                    color: Theme.ccCardBg
                    border.width: 1
                    border.color: Theme.ccCardBorder
                    Text { anchors.centerIn: parent; text: modelData < 0 ? "󰅁" : "󰅂"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const d = new Date(cc.calYear, cc.calMonth + modelData, 1)
                            cc.calYear = d.getFullYear()
                            cc.calMonth = d.getMonth()
                        }
                    }
                }
                Text {
                    visible: modelData === 0
                    anchors.centerIn: parent
                    text: cc.timeLocale.toString(new Date(cc.calYear, cc.calMonth, 1), "MMMM yyyy")
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                    color: Theme.fg
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        rowSpacing: 6
        columnSpacing: 4

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            delegate: Text {
                required property string modelData
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.fgDim
            }
        }

        Repeater {
            model: {
                const f = new Date(cc.calYear, cc.calMonth, 1)
                const off = (f.getDay() + 6) % 7
                const days = new Date(cc.calYear, cc.calMonth + 1, 0).getDate()
                const a = []
                for (let i = 0; i < off; i++) a.push(0)
                for (let d = 1; d <= days; d++) a.push(d)
                return a
            }
            delegate: Rectangle {
                required property int modelData
                readonly property bool today: modelData > 0 && cc.calYear === cc.nowDate.getFullYear() && cc.calMonth === cc.nowDate.getMonth() && modelData === cc.nowDate.getDate()
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 9
                color: today ? Theme.primary : (modelData > 0 ? Theme.ccCardBg : "transparent")
                border.width: modelData > 0 ? 1 : 0
                border.color: today ? Theme.ccActiveBorder : Theme.ccCardBorder
                Text {
                    anchors.centerIn: parent
                    visible: modelData > 0
                    text: modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: today
                    color: today ? Theme.fgOnPrimary : Theme.fg
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}

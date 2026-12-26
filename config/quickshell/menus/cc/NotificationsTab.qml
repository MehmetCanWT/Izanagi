import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: cc.dndOn ? "Do Not Disturb: On" : "Notifications"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: Theme.fg
            Layout.fillWidth: true
        }
        Rectangle {
            Layout.preferredWidth: 68
            Layout.preferredHeight: 26
            radius: 8
            color: Theme.ccCardBg
            border.width: 1
            border.color: Theme.ccCardBorder
            Text { anchors.centerIn: parent; text: "Clear"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (cc.notifRef) cc.notifRef.history = [] } }
        }
        TogglePill {
            active: cc.dndOn
            activeText: "DND"
            inactiveText: "ON"
            onToggled: {
                if (cc.notifRef) cc.notifRef.dnd = !cc.notifRef.dnd
                else cc.dndOn = !cc.dndOn
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            visible: !cc.notifHistory || cc.notifHistory.length === 0
            text: "No notifications"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: Theme.fgDim
        }

        ListView {
            anchors.fill: parent
            clip: true
            spacing: 6
            model: cc.notifHistory
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 54
                radius: 11
                color: Theme.ccCardBg
                border.width: 1
                border.color: Theme.ccCardBorder

                ColumnLayout {
                    anchors { fill: parent; margins: 10 }
                    spacing: 2
                    Text { text: modelData.summary || ""; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: modelData.body || ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim; elide: Text.ElideRight; Layout.fillWidth: true }
                }
            }
        }
    }
}

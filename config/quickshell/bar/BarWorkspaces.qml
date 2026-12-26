import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Row {
    id: workspaces
    spacing: 4

    Repeater {
        model: Hyprland.workspaces
        delegate: Rectangle {
            required property var modelData
            readonly property bool isActive: Hyprland.focusedWorkspace?.id === modelData.id
            visible: modelData.id > 0
            width: isActive ? 28 : 16
            height: 16
            radius: 8
            color: isActive ? Theme.primary : Theme.secondary

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 130 } }

            Text {
                anchors.centerIn: parent
                text: modelData.id
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: isActive ? Font.DemiBold : Font.Medium
                color: isActive ? Theme.fgOnPrimary : Theme.fgOnSecondary
                Behavior on color { ColorAnimation { duration: 130 } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
            }
        }
    }
}

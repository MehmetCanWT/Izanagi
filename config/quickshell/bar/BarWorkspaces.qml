import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Row {
    id: workspaces
    spacing: 5

    Repeater {
        model: Hyprland.workspaces
        delegate: Rectangle {
            required property var modelData
            readonly property bool isActive: Hyprland.focusedWorkspace?.id === modelData.id
            visible: modelData.id > 0
            width: isActive ? 40 : 20
            height: 20
            radius: 10
            color: isActive ? Theme.primary : Theme.secondary

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 130 } }

            Text {
                anchors.centerIn: parent
                text: modelData.id
                font.family: Theme.fontFamily
                font.pixelSize: 11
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

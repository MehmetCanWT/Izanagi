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
            width: 26
            height: 22
            radius: 6
            color: isActive ? Theme.accent : Theme.surfaceAlt

            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                anchors.centerIn: parent
                text: modelData.id
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.bold: isActive
                color: isActive ? Theme.onPrimary : "#ffffff"

                Behavior on color { ColorAnimation { duration: 120 } }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
            }
        }
    }
}

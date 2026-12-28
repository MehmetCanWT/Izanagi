import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Row {
    id: workspaces
    spacing: 4

    function roman(id) {
        const map = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
        return (id >= 1 && id <= 10) ? map[id] : String(id)
    }

    Repeater {
        model: Hyprland.workspaces
        delegate: Rectangle {
            required property var modelData
            readonly property bool isActive: (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1) === modelData.id
            visible: modelData.id > 0
            implicitWidth: isActive ? Math.max(36, wsTxt.implicitWidth + 20) : Math.max(24, wsTxt.implicitWidth + 12)
            height: 28
            radius: 14
            color: isActive ? Theme.primary : Theme.surfaceContainer
            border.width: isActive ? 0 : 1
            border.color: Theme.outlineVariant

            Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 130 } }

            Text {
                id: wsTxt
                anchors.centerIn: parent
                text: workspaces.roman(modelData.id)
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: isActive ? Font.Bold : Font.Medium
                color: isActive ? Theme.fgOnPrimary : Theme.fg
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

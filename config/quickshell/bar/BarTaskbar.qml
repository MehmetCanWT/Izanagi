import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Row {
    id: taskbar
    required property var windows
    spacing: 8

    Repeater {
        model: taskbar.windows
        delegate: Item {
            required property var modelData
            width: 24
            height: 22

            Image {
                visible: modelData.icon.length > 0
                anchors.centerIn: parent
                width: 17
                height: 17
                source: modelData.icon
                sourceSize: Qt.size(17, 17)
                smooth: true
                opacity: modelData.active ? 1.0 : 0.72
            }

            Text {
                visible: modelData.icon.length === 0
                anchors.centerIn: parent
                text: "󰣆"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                color: modelData.active ? "#ffffff" : Theme.textDim
            }

            Rectangle {
                visible: modelData.active
                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                }
                width: 10
                height: 2
                radius: 1
                color: Theme.accent
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: (mouse) => {
                    if (!modelData.address) return
                    const hex = modelData.address.startsWith("0x") ? modelData.address : ("0x" + modelData.address)
                    if (mouse.button === Qt.MiddleButton) {
                        Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + hex + "\" })")
                    } else {
                        Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + hex + "\" })")
                    }
                }
            }
        }
    }
}

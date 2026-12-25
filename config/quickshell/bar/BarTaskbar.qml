import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import ".."

Item {
    id: taskbarRoot
    required property var windows
    property int maxWidth: 280
    implicitWidth: Math.min(taskbarRow.implicitWidth, maxWidth)
    implicitHeight: 28
    clip: true

    Row {
        id: taskbarRow
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: taskbarRoot.windows
            delegate: Item {
                required property var modelData
                width: 24
                height: 28

                // Uniform 18x18 icon box so PNG/SVG icons share exact visual size & baseline
                ClippingRectangle {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -2
                    width: 18
                    height: 18
                    radius: 4
                    color: "transparent"

                    Image {
                        visible: modelData.icon.length > 0
                        anchors.fill: parent
                        source: modelData.icon
                        sourceSize: Qt.size(36, 36)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        opacity: modelData.active ? 1.0 : 0.72
                    }

                    Text {
                        visible: modelData.icon.length === 0
                        anchors.centerIn: parent
                        text: "󰣆"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        color: modelData.active ? Theme.fg : Theme.fgDim
                    }
                }

                Rectangle {
                    visible: modelData.active
                    anchors {
                        bottom: parent.bottom
                        bottomMargin: 1
                        horizontalCenter: parent.horizontalCenter
                    }
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.primary
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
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
}

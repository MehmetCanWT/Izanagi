import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import ".."

Row {
    id: trayRow
    required property var anchorWindow
    visible: SystemTray.items.values.length > 0
    spacing: 8

    Repeater {
        model: SystemTray.items
        delegate: Item {
            id: trayItem
            required property var modelData
            width: 20
            height: 20

            Image {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: modelData.icon
                sourceSize: Qt.size(16, 16)
                smooth: true
            }

            QsMenuAnchor {
                id: trayMenu
                menu: modelData.menu
                anchor.window: trayRow.anchorWindow
                anchor.edges: Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: (mouse) => {
                    const pt = trayItem.mapToItem(null, 0, 0)
                    trayMenu.anchor.rect = Qt.rect(pt.x, pt.y, trayItem.width, trayItem.height + 6)
                    if (mouse.button === Qt.LeftButton) {
                        if (modelData.onlyMenu && modelData.hasMenu) trayMenu.open()
                        else modelData.activate()
                    } else if (mouse.button === Qt.MiddleButton) {
                        modelData.secondaryActivate()
                    } else if (mouse.button === Qt.RightButton) {
                        if (modelData.hasMenu) trayMenu.open()
                    }
                }
            }
        }
    }

    Text {
        text: "|"
        font.family: Theme.fontFamily
        font.pixelSize: 15
        font.bold: true
        color: Theme.accent
    }
}

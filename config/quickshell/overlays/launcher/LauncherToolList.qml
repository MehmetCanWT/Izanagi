import QtQuick
import QtQuick.Layouts
import "../.."

ListView {
    id: resultList
    required property int selectedIndex
    signal hoveredIndex(int index)
    signal activatedItem(var item)

    clip: true
    spacing: 6
    boundsBehavior: Flickable.StopAtBounds
    currentIndex: selectedIndex

    delegate: Rectangle {
        required property var modelData
        required property int index
        readonly property bool sel: index === resultList.selectedIndex

        width: resultList.width
        height: 46
        radius: Theme.radiusMd
        color: sel ? Theme.primaryContainer : (rowMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
        border.width: 1
        border.color: sel ? Theme.primary : Theme.ccCardBorder

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            spacing: Theme.spaceMd

            Image {
                visible: modelData.kind === "window"
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                source: modelData.kind === "window" ? Theme.appIcon(modelData.cls || "") : ""
                sourceSize: Qt.size(32, 32)
                asynchronous: true
                cache: true
            }

            Rectangle {
                visible: modelData.kind === "color"
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                Layout.alignment: Qt.AlignVCenter
                radius: 10
                color: modelData.value || "transparent"
                border.width: 1
                border.color: Theme.subtleBorder
            }

            Text {
                visible: modelData.kind === "action" || modelData.kind === "calc"
                Layout.preferredWidth: 24
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: modelData.glyph || ""
                font.family: Theme.fontFamily
                font.pixelSize: 16
                color: sel ? Theme.fgOnPrimaryContainer : Theme.primary
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                text: modelData.name || ""
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: sel ? Font.DemiBold : Font.Normal
                color: sel ? Theme.fgOnPrimaryContainer : Theme.fg
                elide: Text.ElideRight
            }

            Text {
                visible: (modelData.hint || "").length > 0
                text: modelData.hint || ""
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: sel ? Theme.fgOnPrimaryContainer : Theme.fgDim
                elide: Text.ElideRight
                Layout.maximumWidth: 160
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: rowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: resultList.hoveredIndex(index)
            onClicked: resultList.activatedItem(modelData)
        }
    }
}

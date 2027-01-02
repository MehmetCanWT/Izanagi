import QtQuick
import QtQuick.Layouts
import "../.."

GridView {
    id: appGrid
    required property int selectedIndex
    signal hoveredIndex(int index)
    signal activatedItem(var item)

    readonly property int cols: Math.max(3, Math.min(6, Math.floor(width / 120)))

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / cols)
    cellHeight: 112
    currentIndex: selectedIndex

    delegate: Item {
        required property var modelData
        required property int index
        readonly property bool sel: index === appGrid.selectedIndex

        width: appGrid.cellWidth
        height: appGrid.cellHeight

        Rectangle {
            anchors { fill: parent; margins: 5 }
            radius: Theme.radiusLg
            color: sel
                ? Theme.primaryContainer
                : (tileMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
            border.width: 1
            border.color: sel ? Theme.primary : (tileMa.containsMouse ? Theme.outline : Theme.ccCardBorder)
            Behavior on color { ColorAnimation { duration: 90 } }
            Behavior on border.color { ColorAnimation { duration: 90 } }

            ColumnLayout {
                anchors {
                    fill: parent
                    leftMargin: 8
                    rightMargin: 8
                    topMargin: 12
                    bottomMargin: 8
                }
                spacing: 8

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 46

                    Image {
                        id: appIcon
                        anchors.centerIn: parent
                        width: 44
                        height: 44
                        source: modelData.iconPath || ""
                        sourceSize: Qt.size(96, 96)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: true
                        cache: true
                        visible: status === Image.Ready
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 42
                        height: 42
                        radius: 11
                        color: Theme.surfaceContainerHighest
                        visible: appIcon.status !== Image.Ready
                        Text {
                            anchors.centerIn: parent
                            text: "󰣆"
                            font.family: Theme.fontFamily
                            font.pixelSize: 22
                            color: sel ? Theme.fgOnPrimaryContainer : Theme.primary
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignTop
                    text: modelData.name || ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: sel ? Font.DemiBold : Font.Medium
                    color: sel ? Theme.fgOnPrimaryContainer : Theme.fg
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    lineHeight: 1.15
                }
            }

            MouseArea {
                id: tileMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: appGrid.hoveredIndex(index)
                onClicked: appGrid.activatedItem(modelData)
            }
        }
    }
}

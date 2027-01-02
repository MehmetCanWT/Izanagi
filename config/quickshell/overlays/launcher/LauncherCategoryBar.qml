import QtQuick
import QtQuick.Layouts
import "../.."

RowLayout {
    id: catBar
    required property var categoryDefs
    required property string effectiveMode
    required property bool showLabels

    signal categorySelected(string id)

    Layout.fillWidth: true
    spacing: 6

    Repeater {
        model: catBar.categoryDefs.slice(0, 6)
        delegate: Rectangle {
            required property var modelData
            readonly property bool sel: catBar.effectiveMode === modelData.id
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 36
            radius: Theme.radiusMd - 1
            color: sel ? Theme.primary : (catMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
            border.width: 1
            border.color: sel ? Theme.primary : Theme.ccCardBorder
            Behavior on color { ColorAnimation { duration: 100 } }

            Row {
                anchors.centerIn: parent
                spacing: 5
                Text {
                    text: modelData.icon
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    color: sel ? Theme.fgOnPrimary : Theme.primary
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: modelData.label
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: sel ? Font.Bold : Font.Medium
                    color: sel ? Theme.fgOnPrimary : Theme.fg
                    anchors.verticalCenter: parent.verticalCenter
                    visible: catBar.showLabels
                }
            }

            MouseArea {
                id: catMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: catBar.categorySelected(modelData.id)
            }
        }
    }

    Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 22
        Layout.alignment: Qt.AlignVCenter
        color: Theme.outlineVariant
    }

    Repeater {
        model: catBar.categoryDefs.slice(6)
        delegate: Rectangle {
            required property var modelData
            readonly property bool sel: catBar.effectiveMode === modelData.id
            Layout.preferredWidth: 38
            Layout.preferredHeight: 36
            radius: Theme.radiusMd - 1
            color: sel ? Theme.secondary : (toolMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
            border.width: 1
            border.color: sel ? Theme.secondary : Theme.ccCardBorder
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: modelData.icon
                font.family: Theme.fontFamily
                font.pixelSize: 15
                color: sel ? Theme.fgOnSecondary : Theme.fgDim
            }

            MouseArea {
                id: toolMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: catBar.categorySelected(modelData.id)
            }
        }
    }
}

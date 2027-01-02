import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../.."

RowLayout {
    id: header
    required property string appName
    required property string appIcon
    required property bool isPlaying
    signal focusRequested()

    Layout.fillWidth: true
    spacing: Theme.spaceSm

    Rectangle {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 34
        radius: Theme.radiusSm + 2
        color: appMa.containsMouse ? Theme.ccCardHoverBg : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }

        RowLayout {
            anchors { fill: parent; leftMargin: 4; rightMargin: 8 }
            spacing: Theme.spaceSm

            ClippingRectangle {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                Layout.alignment: Qt.AlignVCenter
                radius: 7
                color: Theme.surfaceContainerHighest
                contentUnderBorder: true
                border.width: 1
                border.color: Theme.ccCardBorder

                Image {
                    id: appLogo
                    anchors.fill: parent
                    anchors.margins: 2
                    visible: header.appIcon.length > 0 && status === Image.Ready
                    source: header.appIcon
                    sourceSize: Qt.size(48, 48)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                }

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    visible: appLogo.status !== Image.Ready || header.appIcon.length === 0
                    text: "󰎆"
                    font.family: Theme.iconFont
                    font.pixelSize: 13
                    color: Theme.primary
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                text: header.appName
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.DemiBold
                color: Theme.fg
                elide: Text.ElideRight
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰏌"
                font.family: Theme.iconFont
                font.pixelSize: 13
                color: appMa.containsMouse ? Theme.primary : Theme.fgDim
            }
        }

        MouseArea {
            id: appMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: header.focusRequested()
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: stRow.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: header.isPlaying ? Theme.primaryContainer : Theme.surfaceContainerHigh
        border.width: 1
        border.color: header.isPlaying ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35) : Theme.ccCardBorder

        RowLayout {
            id: stRow
            anchors.centerIn: parent
            spacing: 5

            Rectangle {
                Layout.preferredWidth: 6
                Layout.preferredHeight: 6
                Layout.alignment: Qt.AlignVCenter
                radius: 3
                color: header.isPlaying ? Theme.primary : Theme.fgDim
            }

            Text {
                text: header.isPlaying ? "Playing" : "Paused"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                color: header.isPlaying ? Theme.fgOnPrimaryContainer : Theme.fgDim
            }
        }
    }
}

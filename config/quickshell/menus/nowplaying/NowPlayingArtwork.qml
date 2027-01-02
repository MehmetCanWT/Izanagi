import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../.."

ClippingRectangle {
    id: art
    required property string artUrl

    Layout.fillWidth: true
    Layout.preferredHeight: 232
    radius: Theme.radiusMd + 2
    color: Theme.surfaceContainerHighest
    contentUnderBorder: true
    border.width: 1
    border.color: Theme.ccCardBorder

    Image {
        anchors.fill: parent
        visible: art.artUrl.length > 0
        source: art.artUrl
        sourceSize: Qt.size(320, 320)
        fillMode: Image.PreserveAspectCrop
        opacity: 0.24
        asynchronous: true
        cache: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, Theme.isDarkPalette ? 0.14 : 0.06) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.isDarkPalette ? 0.42 : 0.18) }
        }
    }

    ClippingRectangle {
        anchors.centerIn: parent
        width: 196
        height: 196
        radius: Theme.radiusMd
        color: Theme.surfaceContainerHigh
        contentUnderBorder: true
        border.width: 1
        border.color: Theme.subtleBorder

        Image {
            id: coverArt
            anchors.fill: parent
            visible: art.artUrl.length > 0
            source: art.artUrl
            sourceSize: Qt.size(392, 392)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
        }

        Text {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            visible: coverArt.status !== Image.Ready || art.artUrl.length === 0
            text: "󰝚"
            font.family: Theme.iconFont
            font.pixelSize: 56
            color: Theme.primary
        }
    }
}

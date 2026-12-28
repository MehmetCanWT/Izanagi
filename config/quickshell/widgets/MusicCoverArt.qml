import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import ".."

Item {
    id: cover
    required property string artUrl
    property bool isVideo: false
    required property string status

    readonly property bool isGif: cover.artUrl.length > 0 && /\.gif(\?.*)?$/i.test(cover.artUrl)
    readonly property bool isStatic: cover.artUrl.length > 0 && !cover.isGif && !/\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(cover.artUrl)

    Layout.fillWidth: true
    Layout.preferredHeight: 268

    Item {
        id: coverVisual
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceContainer
            visible: !cover.isStatic && !cover.isGif
            Text {
                anchors.centerIn: parent
                text: "󰎈"
                font.family: Theme.fontFamily
                font.pixelSize: 48
                color: Theme.accent
            }
        }

        Image {
            anchors.fill: parent
            source: cover.isStatic ? cover.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(268, 268)
            visible: cover.isStatic
        }

        AnimatedImage {
            anchors.fill: parent
            source: cover.isGif ? cover.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(268, 268)
            playing: cover.isGif && cover.status === "Playing"
            visible: cover.isGif
        }
    }

    Rectangle {
        id: coverMask
        anchors.fill: parent
        radius: Theme.radiusMd + 2
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: coverVisual
        maskEnabled: true
        maskSource: coverMask
    }
}

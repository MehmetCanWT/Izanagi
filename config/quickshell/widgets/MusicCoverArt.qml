import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import ".."

Item {
    id: cover
    required property string artUrl
    required property bool isVideo
    required property string status

    Layout.fillWidth: true
    Layout.preferredHeight: 268

    onStatusChanged: {
        if (!isVideo) return
        if (status === "Playing") coverPlayer.play()
        else coverPlayer.pause()
    }

    Item {
        id: coverVisual
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceContainer
            visible: cover.artUrl.length === 0
            Text {
                anchors.centerIn: parent
                text: "󰎈"
                font.family: Theme.fontFamily
                font.pixelSize: 48
                color: Theme.accent
            }
        }

        AnimatedImage {
            anchors.fill: parent
            readonly property bool isRaster: cover.artUrl.length > 0 && !/\.(mp4|webm|mkv|mov)(\?.*)?$/i.test(cover.artUrl)
            source: isRaster ? cover.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(512, 512)
            playing: isRaster && cover.status === "Playing"
            visible: isRaster
        }

        MediaPlayer {
            id: coverPlayer
            source: cover.isVideo ? cover.artUrl : ""
            loops: MediaPlayer.Infinite
            audioOutput: AudioOutput { muted: true }
            videoOutput: coverVideo
            Component.onCompleted: if (cover.isVideo && cover.status === "Playing") play()
            onSourceChanged: {
                if (cover.isVideo && cover.status === "Playing") play()
                else if (!cover.isVideo || !cover.artUrl) stop()
            }
        }

        VideoOutput {
            id: coverVideo
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
            visible: cover.artUrl.length > 0 && cover.isVideo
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

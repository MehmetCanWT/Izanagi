import QtQuick
import QtQuick.Effects
import ".."

Item {
    id: backdrop
    required property bool open
    required property real stageOpacity
    required property string currentPath
    required property var portraitMap

    property string bgSrcA: ""
    property string bgSrcB: ""
    property int bgFront: 0

    function reset() {
        bgSrcA = ""
        bgSrcB = ""
        bgFront = 0
    }

    onCurrentPathChanged: {
        if (!open || currentPath.length === 0) return
        const url = "file://" + currentPath
        if (bgSrcA === "" && bgSrcB === "") {
            bgSrcA = url
            bgFront = 0
        } else if (bgFront === 0 && bgSrcA !== url) {
            if (bgSrcB === url && bgImgB.status === Image.Ready) bgFront = 1
            else bgSrcB = url
        } else if (bgFront === 1 && bgSrcB !== url) {
            if (bgSrcA === url && bgImgA.status === Image.Ready) bgFront = 0
            else bgSrcA = url
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.96 * backdrop.stageOpacity)
    }

    Item {
        id: bgBufA
        readonly property bool isP: !!(backdrop.portraitMap[backdrop.bgSrcA.replace(/^file:\/\//, "")])
        anchors.fill: parent
        opacity: (backdrop.bgFront === 0 ? 1.0 : 0.0) * backdrop.stageOpacity
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Image {
            id: bgImgA
            anchors.fill: parent
            source: backdrop.bgSrcA
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(480, 270)
            asynchronous: true
            cache: true
            visible: false
            onStatusChanged: if (status === Image.Ready && backdrop.open && source.toString() === ("file://" + backdrop.currentPath)) backdrop.bgFront = 0
        }
        MultiEffect {
            anchors.fill: parent
            source: bgImgA
            blurEnabled: true
            blur: 0.72
            blurMax: 36
        }
        Image {
            visible: bgBufA.isP
            anchors.fill: parent
            source: bgBufA.isP ? backdrop.bgSrcA : ""
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(720, 1080)
            asynchronous: true
            cache: true
            opacity: 0.42
        }
    }

    Item {
        id: bgBufB
        readonly property bool isP: !!(backdrop.portraitMap[backdrop.bgSrcB.replace(/^file:\/\//, "")])
        anchors.fill: parent
        opacity: (backdrop.bgFront === 1 ? 1.0 : 0.0) * backdrop.stageOpacity
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Image {
            id: bgImgB
            anchors.fill: parent
            source: backdrop.bgSrcB
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(480, 270)
            asynchronous: true
            cache: true
            visible: false
            onStatusChanged: if (status === Image.Ready && backdrop.open && source.toString() === ("file://" + backdrop.currentPath)) backdrop.bgFront = 1
        }
        MultiEffect {
            anchors.fill: parent
            source: bgImgB
            blurEnabled: true
            blur: 0.72
            blurMax: 36
        }
        Image {
            visible: bgBufB.isP
            anchors.fill: parent
            source: bgBufB.isP ? backdrop.bgSrcB : ""
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(720, 1080)
            asynchronous: true
            cache: true
            opacity: 0.42
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.03, 0.06, 0.44 * backdrop.stageOpacity)
    }
}

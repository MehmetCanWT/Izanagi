import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../.."

Rectangle {
    id: mediaCard
    required property var cc

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 132
    radius: Theme.radiusMd + 2
    color: Theme.ccCardBg
    border.width: 1
    border.color: Theme.ccCardBorder
    clip: true

    Image {
        anchors.fill: parent
        visible: mediaCard.cc.mediaArt.length > 0
        source: mediaCard.cc.mediaArt
        sourceSize: Qt.size(320, 180)
        fillMode: Image.PreserveAspectCrop
        opacity: 0.14
        asynchronous: true
        cache: true
    }

    RowLayout {
        anchors { fill: parent; margins: Theme.padMd }
        spacing: Theme.spaceMd

        ClippingRectangle {
            readonly property int artSz: Math.max(76, Math.min(104, mediaCard.height - Theme.padMd * 2))
            Layout.preferredWidth: artSz
            Layout.preferredHeight: artSz
            Layout.alignment: Qt.AlignVCenter
            radius: Theme.radiusMd
            color: Theme.surfaceContainerHighest
            contentUnderBorder: true
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)

            Image {
                anchors.fill: parent
                visible: mediaCard.cc.mediaArt.length > 0
                source: mediaCard.cc.mediaArt
                sourceSize: Qt.size(256, 256)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }

            Text {
                anchors.centerIn: parent
                visible: !mediaCard.cc.mediaArt
                text: "󰎆"
                font.family: Theme.fontFamily
                font.pixelSize: 34
                color: Theme.primary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            spacing: 4

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                text: mediaCard.cc.mediaTitle || "Not Playing"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLg
                font.bold: true
                color: Theme.fg
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: mediaCard.cc.mediaArtist || "No active player"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.primary
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                visible: mediaCard.cc.mediaStatus.length > 0
                text: mediaCard.cc.mediaStatus + " · " + mediaCard.cc.mediaPos + " / " + mediaCard.cc.mediaLen
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
            }

            RowLayout {
                visible: mediaCard.cc.mediaStatus.length > 0
                Layout.topMargin: 6
                spacing: 10

                Repeater {
                    model: [
                        { g: "󰒮", c: "previous", primary: false },
                        { g: mediaCard.cc.mediaStatus === "Playing" ? "󰏤" : "󰐊", c: "play-pause", primary: true },
                        { g: "󰒭", c: "next", primary: false }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.preferredWidth: modelData.primary ? 34 : 28
                        Layout.preferredHeight: modelData.primary ? 34 : 28
                        radius: width / 2
                        color: modelData.primary ? Theme.primary : (mctlMa.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer)
                        border.width: modelData.primary ? 0 : 1
                        border.color: Theme.outlineVariant

                        Text {
                            anchors.centerIn: parent
                            text: modelData.g
                            font.family: Theme.fontFamily
                            font.pixelSize: modelData.primary ? 15 : 13
                            color: modelData.primary ? Theme.fgOnPrimary : Theme.fg
                        }

                        MouseArea {
                            id: mctlMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaCard.cc.mediaCmd(modelData.c)
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }
    }
}

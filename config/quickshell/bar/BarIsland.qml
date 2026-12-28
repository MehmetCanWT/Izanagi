import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import ".."

// Dynamic center island: Native MPRIS media (click to focus app) | Game HUD telemetry
Rectangle {
    id: island
    property int maxMediaWidth: 400
    property bool mediaOpen: false
    readonly property int artSize: 20
    readonly property int padLeft: 8
    readonly property int padRight: 11
    readonly property int itemSpacing: 8
    readonly property int waveWidth: 10
    signal openSystem()
    signal toggleMedia()

    BarIslandService { id: svc }

    TextMetrics {
        id: mediaMetrics
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontMd
        font.weight: Font.DemiBold
        text: svc.plainLabel
    }

    readonly property int mediaChromeWidth: padLeft + artSize + itemSpacing + itemSpacing + waveWidth + padRight
    readonly property int measuredTextWidth: Math.ceil(Math.max(mediaMetrics.advanceWidth, mediaMetrics.boundingRect.width)) + 2
    readonly property int mediaTargetWidth: Math.min(maxMediaWidth, Math.max(120, mediaChromeWidth + measuredTextWidth))
    readonly property int gameTargetWidth: Math.min(380, Math.max(140, Math.ceil(gameRow.implicitWidth + 28)))

    visible: svc.gameMode || svc.hasMedia
    implicitHeight: 30
    implicitWidth: svc.gameMode ? gameTargetWidth : mediaTargetWidth
    radius: 15
    color: svc.gameMode
        ? (Theme.isDarkPalette ? Qt.rgba(0.06, 0.14, 0.10, 0.96) : Qt.rgba(0.86, 0.98, 0.91, 0.96))
        : (pillHover.hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
    border.width: 1
    border.color: svc.gameMode ? Theme.gameAccent : ((island.mediaOpen || pillHover.hovered) ? Theme.primary : Theme.outlineVariant)
    clip: true

    Behavior on implicitWidth {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }
    Behavior on border.color { ColorAnimation { duration: 160 } }
    Behavior on color { ColorAnimation { duration: 140 } }

    HoverHandler {
        id: pillHover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (svc.gameMode) island.openSystem()
            else if (svc.hasMedia) {
                if (mouse.button === Qt.RightButton) svc.focusPlayer()
                else island.toggleMedia()
            }
        }
    }

    // State 1: Native MPRIS Media Pill
    RowLayout {
        visible: svc.hasMedia
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: island.padLeft
            rightMargin: island.padRight
        }
        spacing: island.itemSpacing

        ClippingRectangle {
            Layout.preferredWidth: island.artSize
            Layout.preferredHeight: island.artSize
            Layout.minimumWidth: island.artSize
            Layout.maximumWidth: island.artSize
            Layout.minimumHeight: island.artSize
            Layout.maximumHeight: island.artSize
            Layout.alignment: Qt.AlignVCenter
            radius: 6
            color: Theme.surfaceContainerHigh
            contentUnderBorder: true
            border.width: 1
            border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.16)

            Text {
                anchors.centerIn: parent
                visible: coverImg.status !== Image.Ready
                text: "󰝚"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.primary
            }

            Image {
                id: coverImg
                anchors.fill: parent
                source: svc.trackArtUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(48, 48)
                asynchronous: true
                cache: true
                smooth: true
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            textFormat: Text.StyledText
            text: svc.richLabel
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
            color: Theme.fg
            maximumLineCount: 1
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        Item {
            Layout.preferredWidth: island.waveWidth
            Layout.minimumWidth: island.waveWidth
            Layout.maximumWidth: island.waveWidth
            Layout.preferredHeight: 12
            Layout.alignment: Qt.AlignVCenter

            RowLayout {
                anchors.fill: parent
                spacing: 2

                Repeater {
                    model: 3
                    delegate: Rectangle {
                        id: barRect
                        required property int index
                        readonly property real idleH: index === 1 ? 8 : (index === 2 ? 5 : 4)
                        Layout.alignment: Qt.AlignBottom
                        Layout.preferredWidth: 2
                        Layout.preferredHeight: idleH
                        radius: 1
                        color: svc.isPlaying ? Theme.primary : Theme.fgDim

                        SequentialAnimation on Layout.preferredHeight {
                            running: svc.isPlaying
                            loops: Animation.Infinite
                            NumberAnimation { to: 3 + (barRect.index % 2); duration: 280 + barRect.index * 90; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 11 - (barRect.index % 2) * 2; duration: 280 + barRect.index * 90; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
        }
    }

    // State 2: Game HUD Pill
    RowLayout {
        id: gameRow
        visible: svc.gameMode
        anchors.centerIn: parent
        spacing: 7

        Rectangle { Layout.preferredWidth: 6; Layout.preferredHeight: 6; Layout.alignment: Qt.AlignVCenter; radius: 3; color: Theme.gameAccent }
        Text { text: "GAME"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.bold: true; color: Theme.gameAccent }
        Text { text: "|"; font.pixelSize: Theme.fontSm; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.28) }
        Text { text: svc.refreshText; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fg }
        Text { visible: svc.gpuTemp >= 0; text: "|"; font.pixelSize: Theme.fontSm; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.28) }
        Text {
            visible: svc.gpuTemp >= 0
            text: svc.gpuTemp + "°C" + (svc.gpuUtil >= 0 ? " " + svc.gpuUtil + "%" : "")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            color: Theme.primary
        }
    }
}

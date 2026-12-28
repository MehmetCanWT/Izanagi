import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property real anchorX: -1

    property bool seekDragging: false
    property bool seekSettling: false
    property real seekLocalPos: 0

    readonly property real displayPos: (seekDragging || seekSettling) ? seekLocalPos : svc.posSec
    readonly property real progress: svc.lenSec > 0 ? Math.max(0, Math.min(1, displayPos / svc.lenSec)) : 0

    NowPlayingService {
        id: svc
        active: root.open
        onHasMediaChanged: if (!hasMedia) root.open = false
    }

    Timer {
        id: seekSettleTimer
        interval: 380
        repeat: false
        onTriggered: root.seekSettling = false
    }

    function toggleMenu(ax) {
        if (!svc.hasMedia && !root.open) return
        if (ax !== undefined && ax >= 0) root.anchorX = ax
        root.open = !root.open
        if (root.open) svc.syncPos()
    }

    function closeMenu(): bool {
        if (!root.open) return false
        root.open = false
        return true
    }

    IpcHandler {
        target: "nowplaying"
        function toggle(): void { root.toggleMenu(-1) }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        alignCenter: true
        panelWidth: 344
        spacing: Theme.spaceMd
        pad: Theme.padLg
        onCloseRequested: root.open = false

        // Top row: Player app logo, name, open-app action, and playback status
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Rectangle {
                id: appBtn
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
                            visible: svc.appIcon.length > 0 && status === Image.Ready
                            source: svc.appIcon
                            sourceSize: Qt.size(48, 48)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            cache: true
                        }

                        Text {
                            anchors.fill: parent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            visible: appLogo.status !== Image.Ready || svc.appIcon.length === 0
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
                        text: svc.appName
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
                    onClicked: {
                        svc.focusPlayer()
                        root.open = false
                    }
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: stRow.implicitWidth + 16
                implicitHeight: 24
                radius: 12
                color: svc.isPlaying ? Theme.primaryContainer : Theme.surfaceContainerHigh
                border.width: 1
                border.color: svc.isPlaying ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35) : Theme.ccCardBorder

                RowLayout {
                    id: stRow
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        Layout.preferredWidth: 6
                        Layout.preferredHeight: 6
                        Layout.alignment: Qt.AlignVCenter
                        radius: 3
                        color: svc.isPlaying ? Theme.primary : Theme.fgDim
                    }

                    Text {
                        text: svc.isPlaying ? "Playing" : "Paused"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        color: svc.isPlaying ? Theme.fgOnPrimaryContainer : Theme.fgDim
                    }
                }
            }
        }

        // Centered square artwork inside soft ambient backdrop
        ClippingRectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 232
            radius: Theme.radiusMd + 2
            color: Theme.surfaceContainerHighest
            contentUnderBorder: true
            border.width: 1
            border.color: Theme.ccCardBorder

            Image {
                anchors.fill: parent
                visible: svc.artUrl.length > 0
                source: svc.artUrl
                sourceSize: Qt.size(320, 320)
                fillMode: Image.PreserveAspectCrop
                opacity: 0.24
                asynchronous: true
                cache: true
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.14) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.42) }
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
                border.color: Qt.rgba(1, 1, 1, 0.18)

                Image {
                    id: coverArt
                    anchors.fill: parent
                    visible: svc.artUrl.length > 0
                    source: svc.artUrl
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
                    visible: coverArt.status !== Image.Ready || svc.artUrl.length === 0
                    text: "󰝚"
                    font.family: Theme.iconFont
                    font.pixelSize: 56
                    color: Theme.primary
                }
            }
        }

        // Title, Artist, Album
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.title || "Not Playing"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLg
                font.bold: true
                color: Theme.fg
                maximumLineCount: 2
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                elide: Text.ElideRight
            }

            Text {
                visible: svc.artist.length > 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.artist
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
                color: Theme.primary
                elide: Text.ElideRight
            }

            Text {
                visible: svc.album.length > 0 && svc.album !== svc.title
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.album
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
                elide: Text.ElideRight
            }
        }

        // Seek / timestamp bar
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Item {
                id: seekBar
                Layout.fillWidth: true
                Layout.preferredHeight: 18

                Rectangle {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: (seekMa.containsMouse || root.seekDragging) ? 6 : 4
                    radius: height / 2
                    color: Theme.sliderTrack
                    Behavior on height { NumberAnimation { duration: 90 } }

                    Rectangle {
                        width: Math.max(0, parent.width * root.progress)
                        height: parent.height
                        radius: parent.radius
                        color: Theme.primary
                    }
                }

                Rectangle {
                    visible: svc.lenSec > 0
                    width: (seekMa.containsMouse || root.seekDragging) ? 14 : 10
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))
                    color: Theme.primary
                    border.width: 2
                    border.color: Theme.fgOnPrimary
                    Behavior on width { NumberAnimation { duration: 90 } }
                }

                MouseArea {
                    id: seekMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: svc.canSeek
                    cursorShape: svc.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

                    function posFromMouse(mx) {
                        const ratio = Math.max(0, Math.min(1, mx / Math.max(1, seekBar.width)))
                        return ratio * svc.lenSec
                    }

                    onPressed: (m) => {
                        root.seekDragging = true
                        root.seekSettling = false
                        seekSettleTimer.stop()
                        root.seekLocalPos = posFromMouse(m.x)
                    }
                    onPositionChanged: (m) => {
                        if (pressed) root.seekLocalPos = posFromMouse(m.x)
                    }
                    onReleased: (m) => {
                        const target = posFromMouse(m.x)
                        root.seekLocalPos = target
                        root.seekDragging = false
                        root.seekSettling = true
                        svc.seekTo(target)
                        seekSettleTimer.restart()
                    }
                    onCanceled: {
                        root.seekDragging = false
                        root.seekSettling = false
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: svc.fmtTime(root.displayPos)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.fgDim
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: svc.lenSec > 0 ? svc.fmtTime(svc.lenSec) : "--:--"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.fgDim
                }
            }
        }

        // Transport controls (Prev / Play-Pause / Next)
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            spacing: 14

            Repeater {
                model: [
                    { icon: "󰒮", act: "previous", primary: false, enabled: svc.canGoPrevious },
                    { icon: svc.isPlaying ? "󰏤" : "󰐊", act: "play-pause", primary: true, enabled: svc.canTogglePlaying },
                    { icon: "󰒭", act: "next", primary: false, enabled: svc.canGoNext }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property int sz: modelData.primary ? 46 : 36
                    Layout.preferredWidth: sz
                    Layout.preferredHeight: sz
                    Layout.alignment: Qt.AlignVCenter
                    radius: sz / 2
                    opacity: modelData.enabled ? 1.0 : 0.42
                    color: modelData.primary
                        ? (ctlMa.containsMouse && modelData.enabled ? Theme.ccPrimaryTop : Theme.primary)
                        : (ctlMa.containsMouse && modelData.enabled ? Theme.surfaceContainerHighest : Theme.ccCardBg)
                    border.width: modelData.primary ? 0 : 1
                    border.color: Theme.ccCardBorder
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.icon
                        font.family: Theme.iconFont
                        font.pixelSize: modelData.primary ? 18 : 15
                        color: modelData.primary ? Theme.fgOnPrimary : Theme.fg
                    }

                    MouseArea {
                        id: ctlMa
                        anchors.fill: parent
                        enabled: modelData.enabled
                        hoverEnabled: true
                        cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: svc.mediaCmd(modelData.act)
                    }
                }
            }
        }
    }
}

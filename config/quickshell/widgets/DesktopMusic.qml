import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: root

    DesktopMusicService { id: svc }

    PanelWindow {
        visible: svc.title.length > 0
        anchors { bottom: true; right: true }
        margins { bottom: 26; right: 28 }
        implicitWidth: 336
        implicitHeight: col.implicitHeight + 12
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 4; rightMargin: 4 }
            spacing: Theme.spaceMd

            MusicLyricsList {
                lines: svc.lyricsLines
                activeIndex: svc.activeLyricIndex
            }

            MusicCoverArt {
                Layout.preferredWidth: 268
                Layout.preferredHeight: 268
                Layout.alignment: Qt.AlignHCenter
                artUrl: svc.artUrl
                isVideo: svc.isVideo
                status: svc.status
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: svc.title
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLg
                    font.bold: true
                    color: Theme.isDarkPalette ? "#ffffff" : Theme.fg
                    style: Text.Outline
                    styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
                    elide: Text.ElideRight
                }

                Text {
                    visible: svc.artist.length > 0
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: svc.artist
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                    color: Theme.primary
                    style: Text.Outline
                    styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
                    elide: Text.ElideRight
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Item {
                    id: seekBar
                    Layout.fillWidth: true
                    Layout.preferredHeight: 14
                    readonly property real ratio: svc.lenSec > 0 ? Math.min(1, Math.max(0, svc.posSec / svc.lenSec)) : 0

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 5
                        radius: 3
                        color: Theme.isDarkPalette ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(0, 0, 0, 0.20)

                        Rectangle {
                            width: parent.width * seekBar.ratio
                            height: parent.height
                            radius: 3
                            color: Theme.primary
                            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }
                    }

                    Rectangle {
                        x: Math.max(0, Math.min(parent.width - width, parent.width * seekBar.ratio - width / 2))
                        anchors.verticalCenter: parent.verticalCenter
                        width: 11
                        height: 11
                        radius: 6
                        color: Theme.primary
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (svc.lenSec > 0) svc.seekTo((mouse.x / width) * svc.lenSec)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: svc.fmtTime(svc.posSec)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fg
                        style: Text.Outline
                        styleColor: Theme.isDarkPalette ? "#bb000000" : "#80ffffff"
                        Layout.fillWidth: true
                    }
                    Text {
                        text: svc.fmtTime(svc.lenSec)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        color: Theme.isDarkPalette ? "#e6ffffff" : Theme.fg
                        style: Text.Outline
                        styleColor: Theme.isDarkPalette ? "#bb000000" : "#80ffffff"
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 18

                Rectangle {
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                    color: prevMa.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30) : Qt.rgba(0, 0, 0, 0.35)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                    Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontFamily; font.pixelSize: 14; color: "#ffffff" }
                    MouseArea { id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: svc.mediaCmd("previous") }
                }

                Rectangle {
                    Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: 21
                    color: Theme.primary
                    Text { anchors.centerIn: parent; text: svc.status === "Playing" ? "󰏤" : "󰐊"; font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.fgOnPrimary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: svc.mediaCmd("play-pause") }
                }

                Rectangle {
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                    color: nextMa.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30) : Qt.rgba(0, 0, 0, 0.35)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                    Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontFamily; font.pixelSize: 14; color: "#ffffff" }
                    MouseArea { id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: svc.mediaCmd("next") }
                }
            }
        }
    }
}

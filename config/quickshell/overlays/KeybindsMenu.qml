import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../components"

Scope {
    id: root
    property bool open: false

    KeybindsParser { id: parser }

    onOpenChanged: {
        if (!open) {
            parser.clear()
            Qt.callLater(gc)
        }
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void {
            if (!root.open) {
                parser.reload()
                root.open = true
                sheetCard.forceActiveFocus()
            } else {
                root.open = false
            }
        }
        function closeIfOpen(): bool {
            if (!root.open) return false
            root.open = false
            return true
        }
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        color: Theme.scrimBg
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        RectangularShadow {
            anchors.fill: sheetCard
            radius: sheetCard.radius
            blur: 32
            spread: 2
            offset: Qt.vector2d(0, 10)
            color: Theme.shadowColor
        }

        Rectangle {
            id: sheetCard
            anchors.centerIn: parent
            width: Math.max(340, Math.min(parent.width - 72, 1520))
            height: Math.max(320, Math.min(parent.height - 84, 660))
            radius: Theme.radiusLg + 2
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.ccPanelBorder
            clip: true
            focus: root.open
            Keys.onEscapePressed: root.open = false

            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: 20 }
                spacing: Theme.spaceLg

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceMd

                    Text {
                        text: "󰌌  Keybinds"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        color: Theme.primary
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "Esc / SUPER+K to close"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        color: Theme.fgDim
                        Layout.alignment: Qt.AlignVCenter
                    }

                    PillButton {
                        icon: "󰅖"
                        hPad: 8
                        minHeight: 30
                        onClicked: root.open = false
                    }
                }

                Flickable {
                    id: kbFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: Math.max(height, colGrid.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        id: kbScroll
                        policy: ScrollBar.AsNeeded
                        width: 4
                    }

                    GridLayout {
                        id: colGrid
                        width: Math.max(1, kbFlick.width - (kbScroll.visible ? 8 : 0))
                        columns: width < 680 ? 1 : (width < 1160 ? 2 : Math.max(1, parser.groupedCols.length))
                        rowSpacing: Theme.spaceLg
                        columnSpacing: Theme.spaceLg

                        Repeater {
                            model: parser.groupedCols
                            delegate: SurfaceCard {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                padH: Theme.padLg
                                padV: Theme.padLg
                                contentSpacing: 7

                                Text {
                                    text: modelData.title
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontMd
                                    font.bold: true
                                    color: Theme.primary
                                    Layout.bottomMargin: 4
                                }

                                Repeater {
                                    model: modelData.items
                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: Theme.spaceMd

                                        Rectangle {
                                            Layout.preferredWidth: kLbl.implicitWidth + 14
                                            Layout.preferredHeight: 24
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: 6
                                            color: Theme.primaryContainer
                                            border.width: 1
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)

                                            Text {
                                                id: kLbl
                                                anchors.centerIn: parent
                                                text: modelData.keys
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                font.bold: true
                                                color: Theme.fgOnPrimaryContainer
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            Layout.alignment: Qt.AlignVCenter
                                            text: modelData.desc
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSm
                                            color: Theme.fg
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

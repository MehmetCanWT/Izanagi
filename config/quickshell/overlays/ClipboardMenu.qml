import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../components"

Scope {
    id: root
    property bool open: false

    ClipboardService {
        id: svc
        onRefreshed: {
            if (svc.filteredItems.length > 0) clipList.currentIndex = 0
        }
        onFilteredItemsChanged: {
            if (clipList.currentIndex >= svc.filteredItems.length) {
                clipList.currentIndex = Math.max(0, svc.filteredItems.length - 1)
            }
        }
    }

    onOpenChanged: {
        if (!open) {
            svc.clear()
            Qt.callLater(gc)
        }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            if (!root.open) {
                svc.query = ""
                searchInput.text = ""
                svc.refresh()
                root.open = true
                clipFocusTimer.restart()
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

    function pickCurrent() {
        if (svc.filteredItems.length > 0 && clipList.currentIndex >= 0) {
            svc.copyItem(svc.filteredItems[clipList.currentIndex].id)
            root.open = false
        }
    }

    PanelWindow {
        visible: root.open
        onVisibleChanged: if (visible && root.open) clipFocusTimer.restart()
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#66000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Timer {
            id: clipFocusTimer
            interval: 25
            repeat: false
            onTriggered: if (root.open) searchInput.forceActiveFocus()
        }

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 28
            spread: 2
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(0, 0, 0, 0.50)
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.max(320, Math.min(parent.width - 48, 840))
            height: Math.max(300, Math.min(parent.height - 80, 680))
            radius: Theme.radiusLg + 2
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant
            clip: true

            MouseArea { anchors.fill: parent; onClicked: (mouse) => mouse.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: Theme.padLg }
                spacing: Theme.spaceMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        radius: Theme.radiusMd
                        color: Theme.ccCardBg
                        border.width: 1
                        border.color: Theme.primary

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: Theme.spaceSm

                            Text {
                                text: "󰅌"
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                color: Theme.primary
                                Layout.alignment: Qt.AlignVCenter
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                color: Theme.fg
                                clip: true
                                focus: root.open
                                onTextChanged: {
                                    svc.query = text
                                    svc.applyFilter()
                                }

                                Keys.onPressed: (event) => {
                                    const len = svc.filteredItems.length
                                    if (event.key === Qt.Key_Escape) {
                                        root.open = false
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Down || (event.key === Qt.Key_S && (event.modifiers & Qt.AltModifier)) || event.key === Qt.Key_Tab) {
                                        if (len > 0) clipList.currentIndex = (clipList.currentIndex + 1) % len
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_W && (event.modifiers & Qt.AltModifier)) || event.key === Qt.Key_Backtab) {
                                        if (len > 0) clipList.currentIndex = (clipList.currentIndex - 1 + len) % len
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        root.pickCurrent()
                                        event.accepted = true
                                    }
                                }

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "Search clipboard..."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize
                                    color: Theme.fgDim
                                    visible: !searchInput.text
                                }
                            }
                        }
                    }

                    PillButton {
                        text: "Clear"
                        danger: true
                        minHeight: 42
                        hPad: 14
                        radius: Theme.radiusMd
                        onClicked: svc.wipeAll()
                    }
                }

                ListView {
                    id: clipList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: svc.filteredItems
                    highlightMoveDuration: 80
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool isCurrent: index === clipList.currentIndex

                        width: clipList.width
                        height: modelData.isImage ? 82 : 46
                        radius: Theme.radiusMd - 2
                        color: isCurrent ? Theme.primaryContainer : Theme.ccCardBg
                        border.width: 1
                        border.color: isCurrent ? Theme.primary : Theme.ccCardBorder

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: Theme.spaceMd

                            Rectangle {
                                visible: modelData.isImage
                                Layout.preferredWidth: 100
                                Layout.preferredHeight: 58
                                Layout.alignment: Qt.AlignVCenter
                                radius: 6
                                color: Theme.surfaceContainerHigh
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: modelData.isImage ? ("file://" + modelData.thumbPath) : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: false
                                    sourceSize: Qt.size(200, 116)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignVCenter
                                text: modelData.preview
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontMd
                                color: isCurrent ? Theme.fgOnPrimaryContainer : Theme.fg
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: clipList.currentIndex = index
                            onClicked: {
                                svc.copyItem(modelData.id)
                                root.open = false
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool open: false
    property int currentIndex: 0
    property var windows: []
    readonly property int cols: Math.max(1, Math.min(4, windows.length))
    readonly property int rows: Math.max(1, Math.min(3, Math.ceil(windows.length / cols)))

    onOpenChanged: {
        if (!open) {
            windows = []
            Qt.callLater(gc)
        }
    }

    IpcHandler {
        target: "switcher"
        function next(): void {
            if (!root.open) {
                root.refreshWindows()
                root.open = root.windows.length > 0
                root.currentIndex = root.windows.length > 1 ? 1 : 0
            } else if (root.windows.length > 0) {
                root.currentIndex = (root.currentIndex + 1) % root.windows.length
            }
        }
        function prev(): void {
            if (!root.open) {
                root.refreshWindows()
                root.open = root.windows.length > 0
                root.currentIndex = Math.max(0, root.windows.length - 1)
            } else if (root.windows.length > 0) {
                root.currentIndex = (root.currentIndex - 1 + root.windows.length) % root.windows.length
            }
        }
        function closeIfOpen(): bool {
            if (!root.open) return false
            root.open = false
            return true
        }
    }

    function refreshWindows() {
        root.windows = [...Hyprland.toplevels.values].filter(t => t && t.title)
    }

    function iconFor(toplevel) {
        const cls = (toplevel.lastIpcObject && toplevel.lastIpcObject.class) ? toplevel.lastIpcObject.class : ""
        return Theme.appIcon(cls)
    }

    function focusCurrent() {
        if (root.windows.length > 0 && root.currentIndex >= 0 && root.currentIndex < root.windows.length) {
            const win = root.windows[root.currentIndex]
            const addr = win.address ? String(win.address) : ""
            if (addr.length > 0) {
                const hex = addr.startsWith("0x") ? addr : ("0x" + addr)
                Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + hex + "\" })")
            }
        }
        root.open = false
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#66000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        RectangularShadow {
            anchors.fill: panelCard
            radius: panelCard.radius
            blur: 28
            spread: 2
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(0, 0, 0, 0.50)
        }

        Rectangle {
            id: panelCard
            anchors.centerIn: parent
            readonly property int cellW: Math.min(276, Math.max(180, Math.floor((parent.width - 72) / root.cols)))
            readonly property int cellH: Math.round(cellW * 0.74)
            width: Math.min(parent.width - 48, root.cols * cellW + Theme.padMd * 2)
            height: Math.min(parent.height - 64, root.rows * cellH + Theme.padMd * 2)
            radius: Theme.radiusLg + 2
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant
            clip: true
            focus: root.open

            MouseArea { anchors.fill: parent; onClicked: (mouse) => mouse.accepted = true }

            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape) {
                    root.open = false
                    event.accepted = true
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab || event.key === Qt.Key_D || event.key === Qt.Key_S) {
                    if (root.windows.length > 0) root.currentIndex = (root.currentIndex + 1) % root.windows.length
                    event.accepted = true
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || event.key === Qt.Key_A || event.key === Qt.Key_W) {
                    if (root.windows.length > 0) root.currentIndex = (root.currentIndex - 1 + root.windows.length) % root.windows.length
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    root.focusCurrent()
                    event.accepted = true
                }
            }

            GridView {
                id: grid
                anchors { fill: parent; margins: Theme.padMd }
                clip: true
                cellWidth: panelCard.cellW
                cellHeight: panelCard.cellH
                model: root.windows
                currentIndex: root.currentIndex
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: index === root.currentIndex

                    width: grid.cellWidth
                    height: grid.cellHeight

                    Rectangle {
                        anchors { fill: parent; margins: 6 }
                        radius: Theme.radiusMd
                        color: isCurrent ? Theme.primaryContainer : Theme.ccCardBg
                        border.width: isCurrent ? 2 : 1
                        border.color: isCurrent ? Theme.primary : Theme.ccCardBorder

                        ColumnLayout {
                            anchors { fill: parent; margins: Theme.padSm }
                            spacing: Theme.spaceSm - 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Image {
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    Layout.alignment: Qt.AlignVCenter
                                    source: root.iconFor(modelData)
                                    sourceSize: Qt.size(16, 16)
                                    smooth: true
                                    visible: status === Image.Ready
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Layout.alignment: Qt.AlignVCenter
                                    text: modelData.title || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    font.bold: isCurrent
                                    color: isCurrent ? Theme.fgOnPrimaryContainer : Theme.fg
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 6
                                    color: isCurrent ? Theme.primary : Theme.surfaceContainerHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.workspace ? modelData.workspace.id : "•"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.bold: true
                                        color: isCurrent ? Theme.fgOnPrimary : Theme.fg
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.radiusSm
                                    color: Theme.surfaceContainerLowest
                                }

                                Item {
                                    id: previewWrap
                                    anchors.fill: parent

                                    ScreencopyView {
                                        anchors.centerIn: parent
                                        captureSource: root.open ? modelData.wayland : null
                                        live: root.open
                                        constraintSize: Qt.size(previewWrap.width, previewWrap.height)
                                    }
                                }

                                Rectangle {
                                    id: previewMask
                                    anchors.fill: parent
                                    radius: Theme.radiusSm
                                    visible: false
                                    layer.enabled: true
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: previewWrap
                                    maskEnabled: true
                                    maskSource: previewMask
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.currentIndex = index
                            onClicked: root.focusCurrent()
                        }
                    }
                }
            }
        }
    }
}

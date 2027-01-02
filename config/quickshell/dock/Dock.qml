import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool hotzoneHovered: false
    property bool edgeHovered: false
    property bool dockHovered: false
    property string hoverLabel: ""
    property real hoverCenterX: 0

    readonly property int iconSize: 40
    readonly property real magScale: 1.24
    readonly property bool revealed: dockModel.windows.length === 0 || root.edgeHovered || root.dockHovered

    DockModel { id: dockModel }

    // Invisible bottom-edge hotzone to summon dock when auto-hidden
    PanelWindow {
        visible: true
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 8
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        HoverHandler {
            onHoveredChanged: {
                root.hotzoneHovered = hovered
                if (hovered) { root.edgeHovered = true; hideDelay.stop() }
                else hideDelay.restart()
            }
        }
    }

    Timer {
        id: hideDelay
        interval: 320
        repeat: false
        onTriggered: { if (!root.dockHovered && !root.hotzoneHovered) root.edgeHovered = false }
    }

    PanelWindow {
        id: dockWin
        visible: root.revealed || dockPill.opacity > 0.01
        anchors { bottom: true }
        margins { bottom: 14 }
        readonly property int maxDockW: (dockWin.screen && dockWin.screen.width > 0) ? (dockWin.screen.width - 24) : 1600
        implicitWidth: Math.min(maxDockW, Math.max(dockRow.implicitWidth + 44, tooltipPill.implicitWidth + 24))
        implicitHeight: root.iconSize + 68
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        Rectangle {
            id: tooltipPill
            visible: root.hoverLabel.length > 0 && root.revealed
            x: Math.max(8, Math.min(dockWin.width - width - 8, root.hoverCenterX - width / 2))
            anchors { bottom: dockPill.top; bottomMargin: 10 }
            implicitWidth: Math.min(260, tipText.implicitWidth + 22)
            implicitHeight: 28
            radius: Theme.radiusSm
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant

            Text {
                id: tipText
                anchors.centerIn: parent
                width: Math.min(240, implicitWidth)
                text: root.hoverLabel
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fg
                elide: Text.ElideRight
            }
        }

        RectangularShadow {
            anchors.fill: dockPill
            radius: dockPill.radius
            blur: 18
            spread: 1
            offset: Qt.vector2d(0, 4)
            color: Qt.rgba(Theme.shadowColor.r, Theme.shadowColor.g, Theme.shadowColor.b, Theme.shadowColor.a * dockPill.opacity)
            transform: Translate { y: dockSlide.y }
        }

        Rectangle {
            id: dockPill
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            implicitWidth: dockRow.implicitWidth + 24
            implicitHeight: root.iconSize + 16
            radius: Theme.radiusLg
            color: Theme.barBackground
            border.width: 1
            border.color: Theme.outlineVariant
            opacity: root.revealed ? 1.0 : 0.0

            transform: Translate {
                id: dockSlide
                y: root.revealed ? 0 : 20
                Behavior on y { NumberAnimation { duration: root.revealed ? 170 : 120; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: root.revealed ? 160 : 120; easing.type: Easing.OutCubic } }

            HoverHandler {
                onHoveredChanged: {
                    root.dockHovered = hovered
                    if (hovered) hideDelay.stop()
                    else { root.hoverLabel = ""; hideDelay.restart() }
                }
            }

            Row {
                id: dockRow
                anchors.centerIn: parent
                spacing: Theme.spaceSm

                DockItem {
                    anchorItem: dockWin.contentItem
                    iconSize: root.iconSize
                    magScale: root.magScale
                    label: "Launcher"
                    fallbackGlyph: "󰀻"
                    accentSurface: true
                    onHoverEntered: (lbl, cx) => { root.hoverLabel = lbl; root.hoverCenterX = cx }
                    onHoverExited: (lbl) => { if (root.hoverLabel === lbl) root.hoverLabel = "" }
                    onTriggered: Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"])
                }

                Repeater {
                    model: dockModel.pinnedItems
                    delegate: DockItem {
                        required property var modelData
                        anchorItem: dockWin.contentItem
                        iconSize: root.iconSize
                        magScale: root.magScale
                        label: modelData.label
                        icon: modelData.icon
                        running: modelData.running
                        active: modelData.active
                        dimmedWhenStopped: true
                        onHoverEntered: (lbl, cx) => { root.hoverLabel = lbl; root.hoverCenterX = cx }
                        onHoverExited: (lbl) => { if (root.hoverLabel === lbl) root.hoverLabel = "" }
                        onTriggered: (m) => {
                            if (modelData.running && (m.button === Qt.MiddleButton || m.button === Qt.RightButton)) {
                                dockModel.focusOrClose(modelData.address, true)
                            } else if (modelData.running) {
                                dockModel.focusOrClose(modelData.address, false)
                            } else {
                                Quickshell.execDetached(modelData.cmd)
                            }
                        }
                    }
                }

                Rectangle {
                    visible: dockModel.windows.length > 0
                    width: 1
                    height: 24
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.outlineVariant
                }

                Repeater {
                    model: dockModel.windows
                    delegate: DockItem {
                        required property var modelData
                        anchorItem: dockWin.contentItem
                        iconSize: root.iconSize
                        magScale: root.magScale
                        label: modelData.label
                        icon: modelData.icon
                        running: false
                        active: modelData.active
                        onHoverEntered: (lbl, cx) => { root.hoverLabel = lbl; root.hoverCenterX = cx }
                        onHoverExited: (lbl) => { if (root.hoverLabel === lbl) root.hoverLabel = "" }
                        onTriggered: (m) => dockModel.focusOrClose(modelData.address, m.button === Qt.MiddleButton || m.button === Qt.RightButton)
                    }
                }
            }
        }
    }
}

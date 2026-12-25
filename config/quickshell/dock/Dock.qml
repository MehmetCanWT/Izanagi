import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool hotzoneHovered: false
    property bool edgeHovered: false
    property bool dockHovered: false
    property int wsRev: 0

    readonly property int iconSize: 40
    readonly property real magScale: 1.25
    readonly property var windows: {
        const _r = root.wsRev
        const fw = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
        if (fw <= 0) return []
        const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
        const out = []
        const list = [...Hyprland.toplevels.values]
        for (let i = 0; i < list.length; i++) {
            const t = list[i]; if (!t) continue
            const tws = t.workspace ? t.workspace.id : (t.lastIpcObject && t.lastIpcObject.workspace ? t.lastIpcObject.workspace.id : -1)
            if (tws !== fw) continue
            const addr = t.address ? String(t.address) : ""
            const cls = (t.wayland && t.wayland.appId)
                ? String(t.wayland.appId)
                : ((t.lastIpcObject && (t.lastIpcObject.class || t.lastIpcObject.initialClass))
                    ? String(t.lastIpcObject.class || t.lastIpcObject.initialClass) : "")
            out.push({
                address: addr,
                icon: Theme.appIcon(cls),
                active: activeAddr.length > 0 && addr === activeAddr
            })
        }
        return out
    }
    readonly property bool revealed: root.windows.length === 0 || root.edgeHovered || root.dockHovered

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            const n = ev.name
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" || n === "activewindowv2" || n === "workspace" || n === "workspacev2") {
                Hyprland.refreshToplevels()
                root.wsRev++
            }
        }
    }
    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() { root.wsRev++ }
    }

    // Invisible bottom-edge hotzone to summon dock when smart auto-hidden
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
        implicitWidth: dockRow.implicitWidth + 32
        implicitHeight: root.iconSize + 38
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        RectangularShadow {
            anchors.fill: dockPill
            radius: dockPill.radius
            blur: 20
            spread: 1
            offset: Qt.vector2d(0, 4)
            color: Qt.rgba(0, 0, 0, 0.45 * dockPill.opacity)
            transform: Translate { y: dockSlide.y }
        }

        Rectangle {
            id: dockPill
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            implicitWidth: dockRow.implicitWidth + 22
            implicitHeight: root.iconSize + 14
            radius: 16
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.42)
            border.width: 1
            border.color: Theme.ccCardBorder
            opacity: root.revealed ? 1.0 : 0.0
            transform: Translate {
                id: dockSlide
                y: root.revealed ? 0 : 20
                Behavior on y { NumberAnimation { duration: root.revealed ? 200 : 150; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] } }
            }
            Behavior on opacity { NumberAnimation { duration: root.revealed ? 160 : 120; easing.type: Easing.OutCubic } }

            // HoverHandler stays true across child icon MouseAreas (unlike MouseArea)
            HoverHandler {
                onHoveredChanged: {
                    root.dockHovered = hovered
                    if (hovered) hideDelay.stop()
                    else hideDelay.restart()
                }
            }

            Row {
                id: dockRow
                anchors.centerIn: parent
                spacing: 8

                // Launcher button at start
                Item {
                    width: root.iconSize
                    height: root.iconSize
                    scale: launchMouse.containsMouse ? root.magScale : 1.0
                    transformOrigin: Item.Bottom
                    Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.45; mass: 0.25 } }

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: launchMouse.containsMouse ? Theme.primary : Theme.ccCardBg
                        border.width: 1
                        border.color: launchMouse.containsMouse ? Theme.ccActiveBorder : Theme.ccCardBorder
                        Text {
                            anchors.centerIn: parent
                            text: "󰀻"
                            font.family: Theme.fontFamily
                            font.pixelSize: 20
                            color: launchMouse.containsMouse ? Theme.fgOnPrimary : Theme.fg
                        }
                    }
                    MouseArea {
                        id: launchMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"])
                    }
                }

                // Separator when windows exist
                Rectangle {
                    visible: root.windows.length > 0
                    width: 1
                    height: 24
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.ccCardBorder
                }

                // Running active-workspace windows
                Repeater {
                    model: root.windows
                    delegate: Item {
                        required property var modelData
                        width: root.iconSize
                        height: root.iconSize
                        scale: wMouse.containsMouse ? root.magScale : 1.0
                        transformOrigin: Item.Bottom
                        Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.45; mass: 0.25 } }

                        Image {
                            visible: modelData.icon.length > 0
                            anchors.centerIn: parent
                            width: root.iconSize - 6
                            height: root.iconSize - 6
                            source: modelData.icon
                            sourceSize: Qt.size(68, 68)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }
                        Text {
                            visible: modelData.icon.length === 0
                            anchors.centerIn: parent
                            text: "󰣆"
                            font.family: Theme.fontFamily
                            font.pixelSize: 24
                            color: modelData.active ? Theme.fg : Theme.fgDim
                        }
                        Rectangle {
                            visible: modelData.active
                            anchors { bottom: parent.bottom; bottomMargin: -3; horizontalCenter: parent.horizontalCenter }
                            width: 6; height: 3; radius: 2
                            color: Theme.primary
                        }
                        MouseArea {
                            id: wMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: (m) => {
                                if (!modelData.address) return
                                const hex = modelData.address.startsWith("0x") ? modelData.address : ("0x" + modelData.address)
                                Hyprland.dispatch(m.button === Qt.MiddleButton
                                    ? `hl.dsp.window.close({ window = "address:${hex}" })`
                                    : `hl.dsp.focus({ window = "address:${hex}" })`)
                            }
                        }
                    }
                }
            }
        }
    }
}

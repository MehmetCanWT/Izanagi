import QtQuick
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
    property string hoverLabel: ""
    property real hoverCenterX: 0

    readonly property int iconSize: 40
    readonly property real magScale: 1.24

    // Pinned quick-launch favorites (focused if running, launched otherwise)
    readonly property var pinnedDefs: [
        { cls: "com.mitchellh.ghostty", match: "ghostty", label: "Ghostty", cmd: ["ghostty"] },
        { cls: "helium-browser", match: "helium", label: "Helium Browser", cmd: ["helium-browser"] },
        { cls: "dev.noctalia.luciole", match: "luciole", label: "Luciole", cmd: ["luciole"] }
    ]

    readonly property var allToplevels: {
        const _r = root.wsRev
        return [...Hyprland.toplevels.values]
    }

    readonly property var pinnedItems: {
        const list = root.allToplevels
        return root.pinnedDefs.map(def => {
            const found = list.find(t => {
                if (!t) return false
                const c = ((t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || "").toLowerCase()
                return c.indexOf(def.match) !== -1
            })
            const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
            const addr = found && found.address ? String(found.address) : ""
            return {
                label: def.label,
                icon: Theme.appIcon(def.cls),
                cmd: def.cmd,
                running: !!found,
                address: addr,
                active: addr.length > 0 && addr === activeAddr
            }
        })
    }

    readonly property var windows: {
        const fw = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
        if (fw <= 0) return []
        const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
        const out = []
        const list = root.allToplevels
        for (let i = 0; i < list.length; i++) {
            const t = list[i]; if (!t) continue
            const tws = t.workspace ? t.workspace.id : (t.lastIpcObject && t.lastIpcObject.workspace ? t.lastIpcObject.workspace.id : -1)
            if (tws !== fw) continue
            const addr = t.address ? String(t.address) : ""
            const cls = (t.wayland && t.wayland.appId)
                ? String(t.wayland.appId)
                : ((t.lastIpcObject && (t.lastIpcObject.class || t.lastIpcObject.initialClass))
                    ? String(t.lastIpcObject.class || t.lastIpcObject.initialClass) : "")
            const title = t.title || (t.lastIpcObject && t.lastIpcObject.title) || cls || "Window"
            out.push({
                address: addr,
                label: title,
                icon: Theme.appIcon(cls),
                active: activeAddr.length > 0 && addr === activeAddr
            })
        }
        return out
    }
    readonly property bool revealed: root.windows.length === 0 || root.edgeHovered || root.dockHovered

    function focusOrClose(addr, close) {
        if (!addr) return
        const hex = addr.startsWith("0x") ? addr : ("0x" + addr)
        Hyprland.dispatch(close
            ? `hl.dsp.window.close({ window = "address:${hex}" })`
            : `hl.dsp.focus({ window = "address:${hex}" })`)
    }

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
        implicitWidth: Math.max(dockRow.implicitWidth + 44, tooltipPill.implicitWidth + 24)
        implicitHeight: root.iconSize + 68
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        // Hover title tooltip above dock
        Rectangle {
            id: tooltipPill
            visible: root.hoverLabel.length > 0 && root.revealed
            x: Math.max(8, Math.min(dockWin.width - width - 8, root.hoverCenterX - width / 2))
            anchors { bottom: dockPill.top; bottomMargin: 10 }
            implicitWidth: Math.min(260, tipText.implicitWidth + 20)
            implicitHeight: 26
            radius: 8
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant
            Text {
                id: tipText
                anchors.centerIn: parent
                width: Math.min(240, implicitWidth)
                text: root.hoverLabel
                font.family: Theme.fontFamily
                font.pixelSize: 11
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
            color: Qt.rgba(0, 0, 0, (Theme.isDarkPalette ? 0.45 : 0.22) * dockPill.opacity)
            transform: Translate { y: dockSlide.y }
        }

        Rectangle {
            id: dockPill
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            implicitWidth: dockRow.implicitWidth + 22
            implicitHeight: root.iconSize + 14
            radius: 16
            color: Theme.barBackground
            border.width: 1
            border.color: Theme.outlineVariant
            opacity: root.revealed ? 1.0 : 0.0
            transform: Translate {
                id: dockSlide
                y: root.revealed ? 0 : 20
                Behavior on y { NumberAnimation { duration: root.revealed ? 200 : 150; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring } }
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
                spacing: 8

                // Launcher button
                Item {
                    id: launchItem
                    width: root.iconSize
                    height: root.iconSize
                    scale: launchMouse.containsMouse ? root.magScale : 1.0
                    transformOrigin: Item.Bottom
                    Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.45; mass: 0.25 } }

                    Rectangle {
                        anchors.fill: parent
                        radius: 11
                        color: launchMouse.containsMouse ? Theme.primary : Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: launchMouse.containsMouse ? Theme.primary : Theme.outlineVariant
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
                        onEntered: {
                            root.hoverLabel = "Launcher"
                            root.hoverCenterX = launchItem.mapToItem(dockWin.contentItem, launchItem.width / 2, 0).x
                        }
                        onExited: if (root.hoverLabel === "Launcher") root.hoverLabel = ""
                        onClicked: Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"])
                    }
                }

                // Pinned favorites
                Repeater {
                    model: root.pinnedItems
                    delegate: Item {
                        id: pinItem
                        required property var modelData
                        width: root.iconSize
                        height: root.iconSize
                        scale: pinMouse.containsMouse ? root.magScale : 1.0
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
                            opacity: modelData.running ? 1.0 : 0.78
                        }
                        Text {
                            visible: modelData.icon.length === 0
                            anchors.centerIn: parent
                            text: "󰣆"
                            font.family: Theme.fontFamily
                            font.pixelSize: 24
                            color: modelData.active ? Theme.primary : Theme.fg
                        }
                        Rectangle {
                            visible: modelData.running
                            anchors { bottom: parent.bottom; bottomMargin: -3; horizontalCenter: parent.horizontalCenter }
                            width: modelData.active ? 10 : 5
                            height: 3; radius: 2
                            color: modelData.active ? Theme.primary : Theme.fgDim
                        }
                        MouseArea {
                            id: pinMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onEntered: {
                                root.hoverLabel = modelData.label
                                root.hoverCenterX = pinItem.mapToItem(dockWin.contentItem, pinItem.width / 2, 0).x
                            }
                            onExited: if (root.hoverLabel === modelData.label) root.hoverLabel = ""
                            onClicked: (m) => {
                                if (modelData.running && (m.button === Qt.MiddleButton || m.button === Qt.RightButton)) {
                                    root.focusOrClose(modelData.address, true)
                                } else if (modelData.running) {
                                    root.focusOrClose(modelData.address, false)
                                } else {
                                    Quickshell.execDetached(modelData.cmd)
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: root.windows.length > 0
                    width: 1; height: 24
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.outlineVariant
                }

                // Active-workspace windows
                Repeater {
                    model: root.windows
                    delegate: Item {
                        id: wItem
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
                            width: 10; height: 3; radius: 2
                            color: Theme.primary
                        }
                        MouseArea {
                            id: wMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onEntered: {
                                root.hoverLabel = modelData.label
                                root.hoverCenterX = wItem.mapToItem(dockWin.contentItem, wItem.width / 2, 0).x
                            }
                            onExited: if (root.hoverLabel === modelData.label) root.hoverLabel = ""
                            onClicked: (m) => root.focusOrClose(modelData.address, m.button === Qt.MiddleButton || m.button === Qt.RightButton)
                        }
                    }
                }
            }
        }
    }
}

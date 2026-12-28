import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import ".."

Row {
    id: trayRow
    required property var anchorWindow
    property bool drawerOpen: false
    property var pinnedNames: ["antigravity", "cachy-update"]
    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/izanagi/tray_pinned.json"
    visible: SystemTray.items.values.length > 0
    spacing: 8

    FileView {
        id: pinFile
        path: trayRow.statePath
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (Array.isArray(parsed)) trayRow.pinnedNames = parsed.map(x => String(x).toLowerCase())
            } catch (e) {}
        }
    }

    function itemKey(item) {
        return String((item && (item.id || item.title || item.tooltipTitle)) || "").toLowerCase()
    }

    function isPinned(item) {
        if (!item) return false
        const k = itemKey(item)
        const title = String(item.title || "").toLowerCase()
        const tip = String(item.tooltipTitle || "").toLowerCase()
        for (let i = 0; i < trayRow.pinnedNames.length; i++) {
            const p = trayRow.pinnedNames[i]
            if (p && (k.indexOf(p) !== -1 || title.indexOf(p) !== -1 || tip.indexOf(p) !== -1)) return true
        }
        return false
    }

    function togglePin(item) {
        const key = itemKey(item)
        if (!key) return
        const next = []
        let removed = false
        for (let i = 0; i < trayRow.pinnedNames.length; i++) {
            const p = trayRow.pinnedNames[i]
            const title = String(item.title || "").toLowerCase()
            const tip = String(item.tooltipTitle || "").toLowerCase()
            if (p && (key.indexOf(p) !== -1 || title.indexOf(p) !== -1 || tip.indexOf(p) !== -1)) {
                removed = true
            } else {
                next.push(p)
            }
        }
        if (!removed) next.push(key)
        trayRow.pinnedNames = next
        const json = JSON.stringify(next).replace(/'/g, "'\\''")
        Quickshell.execDetached(["sh", "-c", `mkdir -p "$(dirname '${trayRow.statePath}')" && printf '%s\n' '${json}' > '${trayRow.statePath}'`])
    }

    function hasUnpinned() {
        const vals = SystemTray.items.values
        for (let i = 0; i < vals.length; i++) {
            if (!trayRow.isPinned(vals[i])) return true
        }
        return false
    }

    Repeater {
        model: SystemTray.items
        delegate: Item {
            id: trayItem
            required property var modelData
            readonly property bool pinned: trayRow.isPinned(modelData)
            readonly property bool shown: trayRow.drawerOpen || pinned
            visible: shown
            width: shown ? 22 : 0
            height: 22
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: 5
                visible: trayRow.drawerOpen && (iconMouse.containsMouse || pinMouse.containsMouse)
                color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
            }

            Image {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: modelData.icon
                sourceSize: Qt.size(36, 36)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }

            QsMenuAnchor {
                id: trayMenu
                menu: modelData.menu
                anchor.window: trayRow.anchorWindow
                anchor.edges: Edges.Bottom
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton && (mouse.modifiers & Qt.ShiftModifier)) {
                        trayRow.togglePin(modelData)
                        return
                    }
                    const pt = trayItem.mapToItem(null, 0, 0)
                    trayMenu.anchor.rect = Qt.rect(pt.x, pt.y, trayItem.width, trayItem.height + 6)
                    if (mouse.button === Qt.LeftButton) {
                        if (modelData.onlyMenu && modelData.hasMenu) trayMenu.open()
                        else modelData.activate()
                    } else if (mouse.button === Qt.MiddleButton) {
                        modelData.secondaryActivate()
                    } else if (mouse.button === Qt.RightButton) {
                        if (modelData.hasMenu) trayMenu.open()
                    }
                }
            }

            // Corner pin/unpin button shown while drawer is expanded & hovered
            Rectangle {
                visible: trayRow.drawerOpen && (iconMouse.containsMouse || pinMouse.containsMouse || trayItem.pinned)
                anchors { top: parent.top; right: parent.right; topMargin: -2; rightMargin: -2 }
                width: 10
                height: 10
                radius: 5
                color: trayItem.pinned ? Theme.primary : Theme.surfaceContainerHighest
                border.width: 1
                border.color: Theme.surface
                z: 4

                Text {
                    anchors.centerIn: parent
                    text: trayItem.pinned ? "󰐃" : "+"
                    font.family: Theme.fontFamily
                    font.pixelSize: 6
                    color: trayItem.pinned ? Theme.fgOnPrimary : Theme.fg
                }

                MouseArea {
                    id: pinMouse
                    anchors.fill: parent
                    anchors.margins: -3
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: trayRow.togglePin(modelData)
                }
            }
        }
    }

    // Drawer toggle chevron pinned on the RIGHT edge so expanding icons leftward NEVER moves it
    Item {
        visible: trayRow.hasUnpinned()
        width: 20
        height: 22
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: chevronMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14) : "transparent"
            Behavior on color { ColorAnimation { duration: 90 } }
        }
        Text {
            anchors.centerIn: parent
            text: trayRow.drawerOpen ? "󰅂" : "󰅁"
            font.family: Theme.fontFamily
            font.pixelSize: 13
            color: trayRow.drawerOpen ? Theme.primary : Theme.fg
        }
        MouseArea {
            id: chevronMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: trayRow.drawerOpen = !trayRow.drawerOpen
        }
    }
}

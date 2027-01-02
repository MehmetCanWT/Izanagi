import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "launcher"

Scope {
    id: root
    property alias open: svc.open
    property int currentIndex: 0

    LauncherService {
        id: svc
        onOpenChanged: {
            if (open) {
                root.currentIndex = 0
                Qt.callLater(() => svc.refreshWindows())
            } else {
                svc.reset()
            }
        }
    }

    Connections {
        target: svc.model
        function onValuesChanged() {
            const len = svc.model.values.length
            if (len === 0) root.currentIndex = -1
            else if (root.currentIndex >= len) root.currentIndex = Math.max(0, len - 1)
            else if (root.currentIndex < 0) root.currentIndex = 0
        }
    }

    function selectCategory(id) {
        const def = svc.categoryDefs.find(c => c.id === id)
        if (!def) return
        svc.mode = id
        const stripped = svc.query.trim().replace(/^[>=@#]\s*/, "")
        searchBar.text = def.kind === "tool"
            ? (def.prefix + (stripped ? " " + stripped : " "))
            : stripped
        svc.query = searchBar.text
        root.currentIndex = 0
        searchBar.focusInput()
    }

    function stepSelection(delta) {
        const len = svc.model.values.length
        if (len <= 0) return
        root.currentIndex = (Math.max(0, root.currentIndex) + delta + len) % len
        if (svc.isGridMode) appGrid.positionViewAtIndex(root.currentIndex, GridView.Contain)
        else resultList.positionViewAtIndex(root.currentIndex, ListView.Contain)
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            if (!svc.open) {
                svc.reset()
                searchBar.text = ""
                root.currentIndex = 0
                svc.open = true
                focusTimer.restart()
            } else {
                svc.open = false
            }
        }
        function closeIfOpen(): bool {
            if (svc.open) { svc.open = false; return true }
            return false
        }
    }

    PanelWindow {
        id: win
        visible: svc.open || box.opacity > 0.01
        onVisibleChanged: if (visible && svc.open) focusTimer.restart()
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: svc.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Timer {
            id: focusTimer
            interval: 20
            repeat: false
            onTriggered: if (svc.open) searchBar.focusInput()
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.scrimBg
            opacity: svc.open ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: svc.open = false }
        }

        RectangularShadow {
            anchors.fill: box
            radius: box.radius
            blur: 22
            spread: 1
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(Theme.shadowColor.r, Theme.shadowColor.g, Theme.shadowColor.b, Theme.shadowColor.a * box.opacity)
            transform: Translate { y: boxSlide.y }
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: Math.max(360, Math.min(parent.width - 40, 760))
            height: Math.max(340, Math.min(parent.height - 64, 548))
            radius: Theme.radiusXl
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant
            clip: true
            opacity: svc.open ? 1.0 : 0.0

            transform: Translate {
                id: boxSlide
                y: svc.open ? 0 : -12
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: Theme.padLg }
                spacing: Theme.spaceMd

                LauncherSearchBar {
                    id: searchBar
                    svc: svc
                    open: svc.open
                    gridCols: appGrid.cols
                    onQueryEdited: (t) => { svc.query = t; root.currentIndex = 0 }
                    onEscapeRequested: svc.open = false
                    onStepRequested: (delta) => root.stepSelection(delta)
                    onCycleCategoryRequested: (dir) => {
                        const idx = svc.categoryDefs.findIndex(c => c.id === svc.effectiveMode)
                        const nextIdx = (idx + dir + svc.categoryDefs.length) % svc.categoryDefs.length
                        root.selectCategory(svc.categoryDefs[nextIdx].id)
                    }
                    onActivateRequested: {
                        const len = svc.model.values.length
                        if (len > 0 && root.currentIndex >= 0 && root.currentIndex < len) {
                            svc.activate(svc.model.values[root.currentIndex])
                        }
                    }
                }

                LauncherCategoryBar {
                    categoryDefs: svc.categoryDefs
                    effectiveMode: svc.effectiveMode
                    showLabels: box.width >= 560
                    onCategorySelected: (id) => root.selectCategory(id)
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        visible: svc.model.values.length === 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: svc.effectiveMode === "calc" ? "󰃬" : "󰍉"
                            font.family: Theme.fontFamily
                            font.pixelSize: 32
                            color: Theme.fgDim
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: svc.effectiveMode === "calc" ? "Type a math expression (e.g. 24 * 60)" : "No matching items"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                            color: Theme.fgDim
                        }
                    }

                    LauncherAppGrid {
                        id: appGrid
                        visible: svc.isGridMode && svc.model.values.length > 0
                        anchors.fill: parent
                        model: svc.isGridMode ? svc.model : []
                        selectedIndex: root.currentIndex
                        onHoveredIndex: (idx) => root.currentIndex = idx
                        onActivatedItem: (item) => svc.activate(item)
                    }

                    LauncherToolList {
                        id: resultList
                        visible: !svc.isGridMode && svc.model.values.length > 0
                        anchors.fill: parent
                        model: !svc.isGridMode ? svc.model : []
                        selectedIndex: root.currentIndex
                        onHoveredIndex: (idx) => root.currentIndex = idx
                        onActivatedItem: (item) => svc.activate(item)
                    }
                }
            }
        }
    }
}

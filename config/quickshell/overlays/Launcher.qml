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
        if (def.kind === "tool") {
            const stripped = svc.query.trim().replace(/^[>=@#]\s*/, "")
            searchInput.text = def.prefix + (stripped ? " " + stripped : " ")
            svc.query = searchInput.text
        } else {
            const stripped = svc.query.trim().replace(/^[>=@#]\s*/, "")
            searchInput.text = stripped
            svc.query = stripped
        }
        root.currentIndex = 0
        searchInput.forceActiveFocus()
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
                searchInput.text = ""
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
            onTriggered: if (svc.open) searchInput.forceActiveFocus()
        }

        // Separate dim backdrop (animating Rectangle opacity avoids fullscreen PanelWindow buffer reallocations)
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.42)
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
            color: Qt.rgba(0, 0, 0, (Theme.isDarkPalette ? 0.50 : 0.22) * box.opacity)
            transform: Translate { y: boxSlide.y }
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: Math.max(420, Math.min(parent.width - 40, 760))
            height: Math.max(360, Math.min(parent.height - 64, 548))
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

                // Top search bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: Theme.radiusMd + 2
                    color: Theme.ccCardBg
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.primary : Theme.ccCardBorder
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: searchInput.forceActiveFocus()
                    }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                        spacing: Theme.spaceSm + 2

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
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
                            focus: svc.open
                            onTextChanged: {
                                svc.query = text
                                root.currentIndex = 0
                            }
                            Keys.onPressed: (e) => {
                                const len = svc.model.values.length
                                const cols = Math.max(1, appGrid.cols)
                                if (e.key === Qt.Key_Escape) {
                                    svc.open = false
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Right) {
                                    if (svc.isGridMode && len > 0) { root.stepSelection(1); e.accepted = true }
                                } else if (e.key === Qt.Key_Left) {
                                    if (svc.isGridMode && len > 0) { root.stepSelection(-1); e.accepted = true }
                                } else if (e.key === Qt.Key_Down || (e.key === Qt.Key_N && (e.modifiers & Qt.ControlModifier))) {
                                    if (len > 0) root.stepSelection(svc.isGridMode ? cols : 1)
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Up || (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier))) {
                                    if (len > 0) root.stepSelection(svc.isGridMode ? -cols : -1)
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                                    const dir = (e.key === Qt.Key_Backtab || (e.modifiers & Qt.ShiftModifier)) ? -1 : 1
                                    const idx = svc.categoryDefs.findIndex(c => c.id === svc.effectiveMode)
                                    const nextIdx = (idx + dir + svc.categoryDefs.length) % svc.categoryDefs.length
                                    root.selectCategory(svc.categoryDefs[nextIdx].id)
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                    if (len > 0 && root.currentIndex >= 0 && root.currentIndex < len) {
                                        svc.activate(svc.model.values[root.currentIndex])
                                    }
                                    e.accepted = true
                                }
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Search apps... (> actions, = calc, @ windows, # colors)"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontMd
                                color: Theme.fgDim
                                visible: !searchInput.text
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: searchInput.text.length > 0
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            Layout.alignment: Qt.AlignVCenter
                            radius: 11
                            color: clrMa.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                color: Theme.fgDim
                            }
                            MouseArea {
                                id: clrMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { searchInput.text = ""; searchInput.forceActiveFocus() }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: escTxt.implicitWidth + 12
                            Layout.preferredHeight: 22
                            Layout.alignment: Qt.AlignVCenter
                            radius: 6
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.outlineVariant
                            Text {
                                id: escTxt
                                anchors.centerIn: parent
                                text: "Esc"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                color: Theme.fgDim
                            }
                        }
                    }
                }

                // Icon category bar (6 app categories | divider | 4 tool modes)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: svc.categoryDefs.slice(0, 6)
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: svc.effectiveMode === modelData.id
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: 36
                            radius: Theme.radiusMd - 1
                            color: sel ? Theme.primary : (catMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
                            border.width: 1
                            border.color: sel ? Theme.primary : Theme.ccCardBorder
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                Text {
                                    text: modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    color: sel ? Theme.fgOnPrimary : Theme.primary
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXs
                                    font.weight: sel ? Font.Bold : Font.Medium
                                    color: sel ? Theme.fgOnPrimary : Theme.fg
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: box.width >= 560
                                }
                            }

                            MouseArea {
                                id: catMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectCategory(modelData.id)
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 22
                        Layout.alignment: Qt.AlignVCenter
                        color: Theme.outlineVariant
                    }

                    Repeater {
                        model: svc.categoryDefs.slice(6)
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: svc.effectiveMode === modelData.id
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 36
                            radius: Theme.radiusMd - 1
                            color: sel ? Theme.secondary : (toolMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
                            border.width: 1
                            border.color: sel ? Theme.secondary : Theme.ccCardBorder
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                color: sel ? Theme.fgOnSecondary : Theme.fgDim
                            }

                            MouseArea {
                                id: toolMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectCategory(modelData.id)
                            }
                        }
                    }
                }

                // Body: Square App Grid (icons + names underneath) OR Tool List
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Empty state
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

                    // Square App Grid
                    GridView {
                        id: appGrid
                        visible: svc.isGridMode && svc.model.values.length > 0
                        anchors.fill: parent
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        readonly property int cols: Math.max(3, Math.min(6, Math.floor(width / 120)))
                        cellWidth: Math.floor(width / cols)
                        cellHeight: 112
                        model: svc.isGridMode ? svc.model : []
                        currentIndex: root.currentIndex

                        delegate: Item {
                            required property var modelData
                            required property int index
                            readonly property bool sel: index === root.currentIndex

                            width: appGrid.cellWidth
                            height: appGrid.cellHeight

                            Rectangle {
                                id: tile
                                anchors { fill: parent; margins: 5 }
                                radius: Theme.radiusLg
                                color: sel
                                    ? Theme.primaryContainer
                                    : (tileMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
                                border.width: 1
                                border.color: sel ? Theme.primary : (tileMa.containsMouse ? Theme.outline : Theme.ccCardBorder)
                                Behavior on color { ColorAnimation { duration: 90 } }
                                Behavior on border.color { ColorAnimation { duration: 90 } }

                                ColumnLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 8
                                        rightMargin: 8
                                        topMargin: 12
                                        bottomMargin: 8
                                    }
                                    spacing: 8

                                    Item {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: 46
                                        Layout.preferredHeight: 46

                                        Image {
                                            id: appIcon
                                            anchors.centerIn: parent
                                            width: 44
                                            height: 44
                                            source: modelData.iconPath || ""
                                            sourceSize: Qt.size(96, 96)
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            asynchronous: true
                                            cache: true
                                            visible: status === Image.Ready
                                        }

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 42
                                            height: 42
                                            radius: 11
                                            color: Theme.surfaceContainerHighest
                                            visible: appIcon.status !== Image.Ready
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰣆"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 22
                                                color: sel ? Theme.fgOnPrimaryContainer : Theme.primary
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignTop
                                        text: modelData.name || ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.weight: sel ? Font.DemiBold : Font.Medium
                                        color: sel ? Theme.fgOnPrimaryContainer : Theme.fg
                                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        lineHeight: 1.15
                                    }
                                }

                                MouseArea {
                                    id: tileMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.currentIndex = index
                                    onClicked: svc.activate(modelData)
                                }
                            }
                        }
                    }

                    // Tool Mode List (Actions, Calc, Windows, Colors)
                    ListView {
                        id: resultList
                        visible: !svc.isGridMode && svc.model.values.length > 0
                        anchors.fill: parent
                        clip: true
                        spacing: 6
                        boundsBehavior: Flickable.StopAtBounds
                        model: !svc.isGridMode ? svc.model : []
                        currentIndex: root.currentIndex

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool sel: index === root.currentIndex
                            width: resultList.width
                            height: 46
                            radius: Theme.radiusMd
                            color: sel ? Theme.primaryContainer : (rowMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
                            border.width: 1
                            border.color: sel ? Theme.primary : Theme.ccCardBorder

                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                spacing: Theme.spaceMd

                                Image {
                                    visible: modelData.kind === "window"
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24
                                    Layout.alignment: Qt.AlignVCenter
                                    source: modelData.kind === "window" ? Theme.appIcon(modelData.cls || "") : ""
                                    sourceSize: Qt.size(32, 32)
                                    asynchronous: true
                                    cache: true
                                }

                                Rectangle {
                                    visible: modelData.kind === "color"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 10
                                    color: modelData.value || "transparent"
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.35)
                                }

                                Text {
                                    visible: modelData.kind === "action" || modelData.kind === "calc"
                                    Layout.preferredWidth: 24
                                    Layout.alignment: Qt.AlignVCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.glyph || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 16
                                    color: sel ? Theme.fgOnPrimaryContainer : Theme.primary
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Layout.alignment: Qt.AlignVCenter
                                    text: modelData.name || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize
                                    font.weight: sel ? Font.DemiBold : Font.Normal
                                    color: sel ? Theme.fgOnPrimaryContainer : Theme.fg
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: (modelData.hint || "").length > 0
                                    text: modelData.hint || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    color: sel ? Theme.fgOnPrimaryContainer : Theme.fgDim
                                    elide: Text.ElideRight
                                    Layout.maximumWidth: 160
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.currentIndex = index
                                onClicked: svc.activate(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}

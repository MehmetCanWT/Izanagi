import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool open: false
    property string query: ""
    property string mode: "apps" // apps | actions | calc | windows | colors
    property var windowsList: []

    readonly property var modeDefs: [
        { id: "apps", label: "Apps", prefix: "" },
        { id: "actions", label: "> Actions", prefix: ">" },
        { id: "calc", label: "= Calc", prefix: "=" },
        { id: "windows", label: "@ Windows", prefix: "@" },
        { id: "colors", label: "# Colors", prefix: "#" }
    ]

    readonly property string effectiveMode: {
        const t = query.trim()
        if (t.startsWith(">")) return "actions"
        if (t.startsWith("=")) return "calc"
        if (t.startsWith("@")) return "windows"
        if (t.startsWith("#")) return "colors"
        return mode
    }

    readonly property string cleanQuery: {
        const t = query.trim()
        if (t.startsWith(">") || t.startsWith("=") || t.startsWith("@") || t.startsWith("#")) {
            return t.slice(1).trim().toLowerCase()
        }
        return t.toLowerCase()
    }

    readonly property string calcResult: {
        if (effectiveMode !== "calc") return ""
        const expr = cleanQuery
        if (!expr || !/^[0-9+\-*/().%\s^eE]+$/.test(expr)) return ""
        try {
            const val = Function('"use strict"; return (' + expr.replace(/\^/g, "**") + ')')()
            if (typeof val === "number" && Number.isFinite(val)) return String(Math.round(val * 1e10) / 1e10)
        } catch (e) {}
        return ""
    }

    readonly property var quickActions: [
        { name: "Toggle Game Mode", hint: "SUPER+ALT+G", icon: "󰓅", run: () => Quickshell.execDetached(["hyprctl", "eval", "IZ_GAMEMODE.toggle()"]) },
        { name: "Wallpaper Picker", hint: "SUPER+W", icon: "󰸉", run: () => Quickshell.execDetached(["qs", "ipc", "call", "wallpaper", "toggle"]) },
        { name: "Palette Settings", hint: "Matugen 4.2", icon: "󰏘", run: () => Quickshell.execDetached(["qs", "ipc", "call", "controlcenter", "openTab", "palette"]) },
        { name: "Control Center", hint: "SUPER+I", icon: "󰋜", run: () => Quickshell.execDetached(["qs", "ipc", "call", "controlcenter", "openTab", "home"]) },
        { name: "Keybinds Sheet", hint: "SUPER+K", icon: "󰌌", run: () => Quickshell.execDetached(["qs", "ipc", "call", "keybinds", "toggle"]) },
        { name: "Reload Quickshell", hint: "restart", icon: "󰑓", run: () => Quickshell.execDetached(["sh", "-c", "pkill -x quickshell; setsid -f quickshell >/tmp/qs_restart.log 2>&1 </dev/null"]) },
        { name: "Lock Screen", hint: "SUPER+L", icon: "󰌾", run: () => Quickshell.execDetached(["qs", "ipc", "call", "lock", "lock"]) }
    ]

    readonly property var colorTokens: [
        { name: "primary", hex: String(Theme.primary) },
        { name: "secondary", hex: String(Theme.secondary) },
        { name: "tertiary", hex: String(Theme.tertiary) },
        { name: "background", hex: String(Theme.background) },
        { name: "surface", hex: String(Theme.surfaceContainer) },
        { name: "fg", hex: String(Theme.fg) }
    ]

    onOpenChanged: {
        if (open) {
            winProc.running = true
        } else {
            query = ""
            mode = "apps"
            Qt.callLater(gc)
        }
    }

    function selectMode(id) {
        root.mode = id
        const def = modeDefs.find(m => m.id === id)
        if (def) {
            const stripped = root.query.trim().replace(/^[>=@#]\s*/, "")
            searchInput.text = def.prefix ? (def.prefix + (stripped ? " " + stripped : " ")) : stripped
            root.query = searchInput.text
        }
        resultList.currentIndex = 0
        searchInput.forceActiveFocus()
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            if (!root.open) {
                root.mode = "apps"
                root.query = ""
                searchInput.text = ""
                resultList.currentIndex = 0
                root.open = true
                searchInput.forceActiveFocus()
            } else {
                root.open = false
            }
        }
        function closeIfOpen(): bool {
            if (root.open) { root.open = false; return true }
            return false
        }
    }

    Process {
        id: winProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text)
                    root.windowsList = Array.isArray(arr) ? arr.filter(w => w && w.mapped) : []
                } catch (e) { root.windowsList = [] }
            }
        }
    }

    ScriptModel {
        id: itemsModel
        values: {
            if (!root.open) return []
            const m = root.effectiveMode
            const q = root.cleanQuery
            if (m === "calc") {
                if (root.calcResult.length === 0) return []
                return [{ kind: "calc", name: q + " = " + root.calcResult, hint: "Copy", value: root.calcResult, icon: "=" }]
            }
            if (m === "actions") {
                return root.quickActions.filter(a => !q || a.name.toLowerCase().includes(q) || a.hint.toLowerCase().includes(q))
                    .map(a => ({ kind: "action", name: a.name, hint: a.hint, glyph: a.icon, run: a.run }))
            }
            if (m === "windows") {
                return root.windowsList.filter(w => !q || (w.title || "").toLowerCase().includes(q) || (w.class || "").toLowerCase().includes(q))
                    .map(w => ({ kind: "window", name: w.title || w.class || "", hint: "WS " + (w.workspace ? w.workspace.id : "?"), addr: w.address || "", cls: w.class || "" }))
            }
            if (m === "colors") {
                return root.colorTokens.filter(c => !q || c.name.includes(q) || c.hex.toLowerCase().includes(q))
                    .map(c => ({ kind: "color", name: c.hex.toUpperCase(), hint: c.name, value: c.hex }))
            }
            const apps = [...DesktopEntries.applications.values]
            apps.sort((a, b) => a.name.localeCompare(b.name))
            const list = q ? apps.filter(a =>
                (a.name || "").toLowerCase().includes(q) ||
                (a.genericName || "").toLowerCase().includes(q) ||
                (a.comment || "").toLowerCase().includes(q) ||
                (a.id || "").toLowerCase().includes(q)
            ) : apps
            return list.map(a => ({ kind: "app", name: a.name || "", hint: a.genericName || a.comment || "", app: a, iconPath: Quickshell.iconPath(a.icon, true) }))
        }
        onValuesChanged: {
            if (resultList.currentIndex >= values.length) resultList.currentIndex = Math.max(0, values.length - 1)
            else if (values.length > 0 && resultList.currentIndex < 0) resultList.currentIndex = 0
        }
    }

    function activateItem(item) {
        if (!item) return
        root.open = false
        if (item.kind === "app" && item.app) item.app.execute()
        else if (item.kind === "action" && item.run) item.run()
        else if (item.kind === "calc" || item.kind === "color") Quickshell.execDetached(["wl-copy", item.value])
        else if (item.kind === "window" && item.addr) Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + item.addr])
    }

    PanelWindow {
        id: win
        visible: root.open || box.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        color: Qt.rgba(0, 0, 0, root.open ? 0.36 : 0.0)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        Behavior on color { ColorAnimation { duration: 150 } }

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        RectangularShadow {
            anchors.fill: box
            radius: box.radius
            blur: 32
            spread: 2
            offset: Qt.vector2d(0, 10)
            color: Qt.rgba(0, 0, 0, 0.56 * box.opacity)
            transform: Translate { y: boxSlide.y }
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 580)
            height: 440
            radius: 20
            color: Theme.glassBg
            border.width: 1
            border.color: Theme.glassRimAccent
            clip: true
            opacity: root.open ? 1.0 : 0.0

            transform: Translate {
                id: boxSlide
                y: root.open ? 0 : -14
                Behavior on y { NumberAnimation { duration: root.open ? 220 : 130; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring } }
            }
            Behavior on opacity { NumberAnimation { duration: root.open ? 160 : 110; easing.type: Easing.OutCubic } }

            // Liquid Glass specular sheen overlay
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.glassSheenTop }
                    GradientStop { position: 0.32; color: "transparent" }
                    GradientStop { position: 1.0; color: Theme.glassSheenBot }
                }
            }

            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 10

                // Search bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    radius: 13
                    color: Theme.glassElevated
                    border.width: 1
                    border.color: Theme.glassRim

                    RowLayout {
                        anchors { fill: parent; leftMargin: 13; rightMargin: 12 }
                        spacing: 10
                        Text {
                            text: "󰍉"
                            font.family: Theme.fontFamily; font.pixelSize: 15; color: Theme.primary
                        }
                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: Theme.fg
                            clip: true
                            focus: root.open
                            onTextChanged: {
                                root.query = text
                                resultList.currentIndex = 0
                            }
                            Keys.onPressed: (e) => {
                                const len = itemsModel.values.length
                                if (e.key === Qt.Key_Escape) { root.open = false; e.accepted = true }
                                else if (e.key === Qt.Key_Down || (e.key === Qt.Key_N && (e.modifiers & Qt.ControlModifier))) {
                                    if (len > 0) resultList.currentIndex = (resultList.currentIndex + 1) % len
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Up || (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier))) {
                                    if (len > 0) resultList.currentIndex = (resultList.currentIndex - 1 + len) % len
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Tab) {
                                    const idx = root.modeDefs.findIndex(m => m.id === root.effectiveMode)
                                    root.selectMode(root.modeDefs[(idx + 1) % root.modeDefs.length].id)
                                    e.accepted = true
                                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                    if (len > 0) root.activateItem(itemsModel.values[resultList.currentIndex])
                                    e.accepted = true
                                }
                            }
                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Search apps, > actions, = calc, @ windows..."
                                font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.fgDim
                                visible: !searchInput.text
                            }
                        }
                        Text {
                            text: "Esc"
                            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim
                        }
                    }
                }

                // Prefix mode strip
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: root.modeDefs
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: root.effectiveMode === modelData.id
                            Layout.preferredWidth: modeTxt.implicitWidth + 18
                            Layout.preferredHeight: 26
                            radius: 13
                            color: sel ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Qt.rgba(1, 1, 1, 0.05)
                            border.width: 1
                            border.color: sel ? Theme.glassRimAccent : Qt.rgba(1, 1, 1, 0.10)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Text {
                                id: modeTxt
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.fontFamily; font.pixelSize: 11
                                color: sel ? Theme.glassPrimaryHi : Theme.fgDim
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectMode(modelData.id)
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                }

                // Results list
                ListView {
                    id: resultList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: itemsModel
                    highlightMoveDuration: 90
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool sel: index === resultList.currentIndex
                        width: resultList.width
                        height: 44
                        radius: 12
                        color: sel ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18) : "transparent"
                        border.width: sel ? 1 : 0
                        border.color: Theme.glassRimAccent

                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                            spacing: 10

                            Image {
                                visible: modelData.kind === "app" || modelData.kind === "window"
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                source: modelData.kind === "app" ? (modelData.iconPath || "") : Theme.appIcon(modelData.cls || "")
                                sourceSize: Qt.size(28, 28)
                                asynchronous: true
                                cache: true
                            }
                            Rectangle {
                                visible: modelData.kind === "color"
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 18
                                radius: 9
                                color: modelData.value || "transparent"
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                            }
                            Text {
                                visible: modelData.kind === "action" || modelData.kind === "calc"
                                Layout.preferredWidth: 22
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.glyph || modelData.icon || ""
                                font.family: Theme.fontFamily; font.pixelSize: 15
                                color: Theme.primary
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: sel ? Font.DemiBold : Font.Normal
                                color: Theme.fg
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: (modelData.hint || "").length > 0
                                text: modelData.hint || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.fgDim
                                elide: Text.ElideRight
                                Layout.maximumWidth: 150
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: resultList.currentIndex = index
                            onClicked: root.activateItem(modelData)
                        }
                    }
                }
            }
        }
    }
}

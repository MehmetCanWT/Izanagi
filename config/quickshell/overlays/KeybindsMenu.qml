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
    property var allBinds: []
    property var groupedCols: []

    onOpenChanged: {
        if (!open) {
            allBinds = []
            groupedCols = []
            Qt.callLater(gc)
        }
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void {
            if (!root.open) {
                root.loadBinds()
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

    function loadBinds() { bindsFile.reload() }

    function humanDesc(act) {
        if (act === "launcher") return "Open App Launcher"
        if (act === "terminal") return "Open Ghostty Terminal"
        if (act === "fileManager") return "Open Luciole (tiled)"
        if (act === "browser") return "Open Helium Browser"
        if (act.includes("wallpaper toggle")) return "Open Wallpaper Picker"
        if (act.includes("clipboard toggle")) return "Open Clipboard History"
        if (act.includes("keybinds toggle")) return "Show Keybinds Sheet"
        if (act.includes("controlcenter toggle home")) return "Control Center"
        if (act.includes("controlcenter toggle notifications")) return "Notifications Panel"
        if (act.includes("controlcenter toggle power")) return "Power / Log Out Menu"
        if (act.includes("lock lock")) return "Lock Screen"
        if (act.includes("switcher next")) return "Next Window"
        if (act.includes("switcher prev")) return "Previous Window"
        if (act.includes("overview.toggle()")) return "Overview (workspace)"
        if (act.includes("overview.toggle(all)")) return "Overview (all)"
        if (act.includes("window.close")) return "Close Window"
        if (act.includes("window.float")) return "Toggle Floating"
        if (act.includes("fullscreen(0)")) return "True Fullscreen"
        if (act.includes("window.pseudo")) return "Toggle Pseudo"
        if (act.includes("togglesplit")) return "Toggle Split"
        if (act.includes("show-desktop.sh")) return "Show Desktop"
        if (act.includes("toggle_special")) return "Toggle Scratchpad"
        if (act.includes("special:magic")) return "Move to Scratchpad"
        if (act.includes("direction = left") && act.includes("focus")) return "Focus Left"
        if (act.includes("direction = right") && act.includes("focus")) return "Focus Right"
        if (act.includes("direction = up") && act.includes("focus")) return "Focus Up"
        if (act.includes("direction = down") && act.includes("focus")) return "Focus Down"
        if (act.includes("direction = left") && act.includes("swap")) return "Swap Left"
        if (act.includes("direction = right") && act.includes("swap")) return "Swap Right"
        if (act.includes("direction = up") && act.includes("swap")) return "Swap Up"
        if (act.includes("direction = down") && act.includes("swap")) return "Swap Down"
        if (act.includes("e+1")) return "Next Workspace"
        if (act.includes("e-1")) return "Previous Workspace"
        if (act.includes("screenshot.sh region")) return "Screenshot Region"
        if (act.includes("screenshot.sh full")) return "Screenshot Fullscreen"
        if (act.includes("open_editor")) return "Screenshot Editor"
        if (act.includes("open(fullscreen)")) return "Screenshot Fullscreen"
        if (act.includes("record_toggle")) return "Record Toggle"
        if (act.includes("AUDIO_SINK") && act.includes("5%+")) return "Volume +5%"
        if (act.includes("AUDIO_SINK") && act.includes("5%-")) return "Volume -5%"
        if (act.includes("AUDIO_SINK") && act.includes("toggle")) return "Mute Speaker"
        if (act.includes("AUDIO_SOURCE")) return "Mute Microphone"
        if (act.includes("brightnessctl") && act.includes("+5%")) return "Brightness +5%"
        if (act.includes("brightnessctl") && act.includes("5%-")) return "Brightness -5%"
        if (act.includes("playerctl") && act.includes("next")) return "Next Track"
        if (act.includes("playerctl") && act.includes("prev")) return "Previous Track"
        if (act.includes("playerctl") && act.includes("play-pause")) return "Play / Pause"
        return act
    }

    function catFor(keys, desc) {
        if (/^(XF86|Print|SHIFT \+ Print|ALT \+ Print)/.test(keys) || /workspace|Track|Volume|Brightness|Mute|Screenshot|Record|Play/i.test(desc)) return 3
        if (/^(Focus|Swap)/.test(desc)) return 2
        if (/Window|Floating|Fullscreen|Pseudo|Split|Desktop|Scratchpad|Overview|Mouse|Drag/.test(desc)) return 1
        return 0
    }

    function parseLua(src) {
        const seenKeys = ({})
        const items = [
            { keys: "SUPER + 1..0", desc: "Switch to workspace 1-10", cat: 3 },
            { keys: "SUPER + SHIFT + 1..0", desc: "Move to workspace 1-10", cat: 3 },
            { keys: "SUPER + Drag", desc: "Move / Resize window", cat: 1 },
            { keys: "SUPER + F", desc: "Smart Fullscreen", cat: 1 }
        ]
        for (const it of items) seenKeys[it.keys] = true
        for (const rawLine of src.split("\n")) {
            const line = rawLine.trim()
            if (!line.startsWith("hl.bind(")) continue
            const m = line.match(/^hl\.bind\(([^,]+),\s*(.+)\)$/)
            if (!m) continue
            const rawKey = m[1].trim()
                .replace(/mainMod\s*\.\.\s*"/g, '"SUPER')
                .replace(/"/g, "")
                .replace(/\s+/g, " ")
            if (rawKey.includes("mouse:272") || rawKey.includes("mouse:273") || rawKey.includes(".. key")) continue
            const rawAct = m[2].trim()
                .replace(/,\s*\{[^}]*\}\s*$/, "")
                .replace(/^hl\.dsp\.exec_cmd\((.*)\)$/, "$1")
                .replace(/^hl\.dsp\./, "")
                .replace(/hl\.plugin\.hyprcapture\./, "hyprcapture: ")
                .replace(/["']/g, "")
            if (rawAct.startsWith("function")) continue
            if (seenKeys[rawKey]) continue
            seenKeys[rawKey] = true
            const desc = root.humanDesc(rawAct)
            items.push({ keys: rawKey, desc: desc, cat: root.catFor(rawKey, desc) })
        }
        root.allBinds = items
        root.applyFilter()
    }

    function applyFilter() {
        const names = ["Apps & Shell", "Windows & Layout", "Focus & Swap", "Workspaces, Media & Capture"]
        const buckets = [[], [], [], []]
        for (const b of root.allBinds) {
            buckets[b.cat || 0].push(b)
        }
        root.groupedCols = names.map((title, idx) => ({ title: title, items: buckets[idx] })).filter(c => c.items.length > 0)
    }

    FileView {
        id: bindsFile
        path: Quickshell.env("HOME") + "/.config/hypr/configs/keybinds.lua"
        onLoaded: root.parseLua(text())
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
            anchors.fill: sheetCard
            radius: sheetCard.radius
            blur: 32
            spread: 2
            offset: Qt.vector2d(0, 10)
            color: "#99000000"
        }

        Rectangle {
            id: sheetCard
            anchors.centerIn: parent
            width: Math.min(parent.width - 120, 1520)
            height: Math.min(parent.height - 120, 636)
            radius: 18
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.ccPanelBorder
            focus: root.open
            Keys.onEscapePressed: root.open = false

            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: 22 }
                spacing: 16

                // Clean header (plain cheat sheet — no search box)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 2
                    spacing: 12
                    Text {
                        text: "󰌌  Keybinds"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        color: Theme.primary
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "Esc / SUPER+K to close"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.fgDim
                    }
                    Rectangle {
                        width: 30; height: 30; radius: 8
                        color: closeMouse.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                        border.width: 1; border.color: Theme.ccCardBorder
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.fg }
                        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open = false }
                    }
                }

                // Horizontal reading-page columns (zero vertical scrollbar)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    Repeater {
                        model: root.groupedCols
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 14
                            color: Theme.ccCardBg
                            border.width: 1
                            border.color: Theme.ccCardBorder
                            clip: true

                            ColumnLayout {
                                anchors { fill: parent; margins: 16 }
                                spacing: 6

                                Text {
                                    text: modelData.title
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.primary
                                    Layout.bottomMargin: 4
                                }

                                Repeater {
                                    model: modelData.items
                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Rectangle {
                                            Layout.preferredWidth: kLbl.implicitWidth + 14
                                            Layout.preferredHeight: 23
                                            radius: 6
                                            color: Theme.primaryContainer
                                            border.width: 1
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)

                                            Text {
                                                id: kLbl
                                                anchors.centerIn: parent
                                                text: modelData.keys
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: Theme.fgOnPrimaryContainer
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.desc
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: Theme.fg
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Item { Layout.fillHeight: true }
                            }
                        }
                    }
                }
            }
        }
    }
}

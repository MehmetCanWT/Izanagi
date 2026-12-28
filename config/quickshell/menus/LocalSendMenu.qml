import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property real anchorX: -1
    property bool running: false
    property string lanIp: ""
    property string aliasName: "Izanagi-PC"
    property string saveDir: Quickshell.env("HOME") + "/Downloads"
    property bool copiedIp: false

    function toggleMenu(ax) {
        if (ax !== undefined && ax >= 0) root.anchorX = ax
        root.open = !root.open
        if (root.open) refresh()
    }

    function closeMenu(): bool {
        if (!root.open) return false
        root.open = false
        return true
    }

    function refresh() {
        if (!statusProc.running) statusProc.running = true
        prefsFile.reload()
    }

    IpcHandler {
        target: "localsend"
        function toggle(): void { root.toggleMenu(-1) }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    FileView {
        id: prefsFile
        path: Quickshell.env("HOME") + "/.local/share/org.localsend.localsend_app/shared_preferences.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d["flutter.ls_alias"]) root.aliasName = String(d["flutter.ls_alias"])
                if (d["flutter.ls_destination"]) root.saveDir = String(d["flutter.ls_destination"])
            } catch (e) {}
        }
    }

    Process {
        id: statusProc
        command: [
            "sh", "-c",
            "up=0; pgrep -x localsend >/dev/null 2>&1 && up=1; " +
            "ip=$(ip -4 -br addr show scope global 2>/dev/null | awk '$2==\"UP\"{sub(/\\/.*/,\"\",$3); print $3; exit}'); " +
            "printf '%s\\n%s\\n' \"$up\" \"$ip\""
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                root.running = (lines[0] || "").trim() === "1"
                root.lanIp = (lines[1] || "").trim()
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: if (!statusProc.running) statusProc.running = true
    }

    Timer { id: actionRefresh; interval: 900; repeat: false; onTriggered: root.refresh() }
    Timer { id: copyReset; interval: 1200; repeat: false; onTriggered: root.copiedIp = false }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 332
        spacing: Theme.spaceMd
        onCloseRequested: root.open = false

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Rectangle {
                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                Layout.alignment: Qt.AlignVCenter
                radius: 4
                color: root.running ? Theme.gameAccent : Theme.fgDim
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                text: "LocalSend"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLg
                font.bold: true
                color: Theme.fg
                elide: Text.ElideRight
            }

            PillButton {
                text: root.running ? "Stop" : "Start"
                active: !root.running
                danger: root.running
                minHeight: 26
                onClicked: {
                    if (root.running) Quickshell.execDetached(["pkill", "-x", "localsend"])
                    else Quickshell.execDetached(["localsend", "--hidden"])
                    actionRefresh.restart()
                }
            }
        }

        SurfaceCard {
            padH: Theme.padMd
            padV: Theme.padSm
            contentSpacing: Theme.spaceSm - 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceSm
                Text { text: "Alias"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fgDim; Layout.fillWidth: true }
                Text { text: root.aliasName; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.maximumWidth: 185 }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceSm
                Text { text: "Address"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fgDim; Layout.fillWidth: true }
                Text {
                    text: root.lanIp ? (root.lanIp + ":53317") : "Offline"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: root.lanIp ? Theme.primary : Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }
                PillButton {
                    visible: root.lanIp.length > 0
                    icon: root.copiedIp ? "󰄬" : "󰆏"
                    hPad: 6
                    vPad: 3
                    minHeight: 22
                    fontSize: Theme.fontSm
                    onClicked: {
                        Quickshell.execDetached(["wl-copy", root.lanIp + ":53317"])
                        root.copiedIp = true
                        copyReset.restart()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceSm
                Text { text: "Folder"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.fgDim; Layout.fillWidth: true }
                Text {
                    text: root.saveDir.replace(Quickshell.env("HOME"), "~")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: Theme.fg
                    elide: Text.ElideLeft
                    Layout.maximumWidth: 185
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.spaceSm
            columnSpacing: Theme.spaceSm

            Repeater {
                model: [
                    { icon: "󰏌", label: "Open App", act: "open" },
                    { icon: "󰉋", label: "Downloads", act: "dir" },
                    { icon: "󰅍", label: "Send Text", act: "clip" },
                    { icon: "󰒍", label: "Restart", act: "restart" }
                ]
                delegate: PillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: modelData.icon
                    text: modelData.label
                    minHeight: 36
                    onClicked: {
                        if (modelData.act === "open") {
                            root.open = false
                            Quickshell.execDetached(["localsend"])
                        } else if (modelData.act === "dir") {
                            root.open = false
                            Quickshell.execDetached(["sh", "-c", "command -v luciole >/dev/null && exec luciole \"$1\" || exec xdg-open \"$1\"", "_", root.saveDir])
                        } else if (modelData.act === "clip") {
                            root.open = false
                            Quickshell.execDetached(["ghostty", "-e", "bash", "-c", "txt=$(wl-paste 2>/dev/null || true); if [ -n \"$txt\" ]; then /usr/lib/localsend/localsend-cli send --text \"$txt\"; else echo 'Clipboard empty'; fi; read -r -p 'Enter to close...' _"])
                        } else if (modelData.act === "restart") {
                            Quickshell.execDetached(["sh", "-c", "pkill -x localsend 2>/dev/null || true; sleep 0.4; exec localsend --hidden"])
                            actionRefresh.restart()
                        }
                    }
                }
            }
        }
    }
}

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

    Timer {
        id: actionRefresh
        interval: 900
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: copyReset
        interval: 1200
        repeat: false
        onTriggered: root.copiedIp = false
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        panelWidth: 324
        spacing: 10
        onCloseRequested: root.open = false

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 4
                color: root.running ? Theme.gameAccent : Theme.fgDim
            }

            Text {
                Layout.fillWidth: true
                text: "LocalSend"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.bold: true
                color: Theme.fg
            }

            Rectangle {
                Layout.preferredWidth: toggleTxt.implicitWidth + 18
                Layout.preferredHeight: 26
                radius: 8
                color: root.running ? Theme.surfaceContainerHigh : Theme.primary
                border.width: root.running ? 1 : 0
                border.color: Theme.outlineVariant
                Text {
                    id: toggleTxt
                    anchors.centerIn: parent
                    text: root.running ? "Stop" : "Start"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: true
                    color: root.running ? Theme.error : Theme.fgOnPrimary
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.running) {
                            Quickshell.execDetached(["pkill", "-x", "localsend"])
                        } else {
                            Quickshell.execDetached(["localsend", "--hidden"])
                        }
                        actionRefresh.restart()
                    }
                }
            }
        }

        // Device Info Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: infoCol.implicitHeight + 20
            radius: 12
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.outlineVariant

            ColumnLayout {
                id: infoCol
                anchors { fill: parent; margins: 10 }
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Alias"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim; Layout.fillWidth: true }
                    Text { text: root.aliasName; font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.fg }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Address"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim; Layout.fillWidth: true }
                    Text {
                        text: root.lanIp ? (root.lanIp + ":53317") : "Offline"
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: root.lanIp ? Theme.primary : Theme.fgDim
                    }
                    Rectangle {
                        visible: root.lanIp.length > 0
                        Layout.preferredWidth: 22; Layout.preferredHeight: 20; radius: 6
                        color: Theme.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: root.copiedIp ? "󰄬" : "󰆏"
                            font.family: Theme.fontFamily; font.pixelSize: 11
                            color: root.copiedIp ? Theme.gameAccent : Theme.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["wl-copy", root.lanIp + ":53317"])
                                root.copiedIp = true
                                copyReset.restart()
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Folder"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim; Layout.fillWidth: true }
                    Text {
                        text: root.saveDir.replace(Quickshell.env("HOME"), "~")
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg
                        elide: Text.ElideLeft
                        Layout.maximumWidth: 185
                    }
                }
            }
        }

        // Action buttons
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: [
                    { icon: "󰏌", label: "Open App", act: "open" },
                    { icon: "󰉋", label: "Downloads", act: "dir" },
                    { icon: "󰅍", label: "Send Text", act: "clip" },
                    { icon: "󰒍", label: "Restart", act: "restart" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 10
                    color: actMa.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: Theme.outlineVariant
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: modelData.icon; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.primary }
                        Text { text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
                    }
                    MouseArea {
                        id: actMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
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
}

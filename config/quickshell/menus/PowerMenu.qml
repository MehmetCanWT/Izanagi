import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Scope {
    id: root
    property bool open: false

    function toggleMenu(): void { root.open = !root.open }

    function closeMenu(): bool {
        if (root.open) {
            root.open = false
            return true
        }
        return false
    }

    IpcHandler {
        target: "power"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    PanelWindow {
        visible: root.open || powerCard.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#66000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Rectangle {
            id: powerCard
            anchors.centerIn: parent
            width: 440
            height: 130
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.border
            focus: root.open
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: (mouse) => mouse.accepted = true
            }

            Keys.onEscapePressed: root.open = false

            RowLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 12

                Repeater {
                    model: [
                        { label: "Lock", icon: "", cmd: ["qs", "ipc", "call", "lock", "lock"], accent: false },
                        { label: "Log Out", icon: "󰍃", cmd: ["sh", "-c", "if [ -n \"${HYPRLAND_INSTANCE_SIGNATURE:-}\" ] && command -v hyprctl >/dev/null 2>&1; then hyprctl dispatch exit; else loginctl terminate-session \"${XDG_SESSION_ID:-}\" 2>/dev/null || loginctl terminate-user \"$USER\"; fi"], accent: false },
                        { label: "Reboot", icon: "󰜉", cmd: ["systemctl", "reboot"], accent: false },
                        { label: "Shutdown", icon: "⏻", cmd: ["systemctl", "poweroff"], accent: true }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 12
                        color: btnMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                        border.width: 1
                        border.color: modelData.accent ? Theme.error : "#22ffffff"
                        Behavior on color { ColorAnimation { duration: 110 } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.icon
                                font.family: Theme.fontFamily
                                font.pixelSize: 22
                                color: modelData.accent ? Theme.error : Theme.accent
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                                color: "#ffffff"
                            }
                        }

                        MouseArea {
                            id: btnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.open = false
                                Quickshell.execDetached(modelData.cmd)
                            }
                        }
                    }
                }
            }
        }
    }
}

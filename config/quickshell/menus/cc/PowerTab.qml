import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 12

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 74
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        RowLayout {
            anchors { fill: parent; margins: 16 }
            Text {
                text: (cc.batStatus === "Charging" || cc.batStatus === "Full") ? "󰚥" : "󰁹"
                font.family: Theme.fontFamily
                font.pixelSize: 24
                color: Theme.primary
            }
            ColumnLayout {
                Layout.fillWidth: true
                Text { text: cc.batPct >= 0 ? "Battery " + cc.batPct + "%" : "AC Power"; font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.fg }
                Text { text: cc.batStatus || "Unknown"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
            }
            TogglePill {
                active: cc.caffeineOn
                activeText: "AWAKE"
                inactiveText: "IDLE"
                pillWidth: 56
                onToggled: cc.toggleCaffeine()
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [
                { id: "power-saver", l: "Saver", i: "󰌪" },
                { id: "balanced", l: "Balanced", i: "󰾅" },
                { id: "performance", l: "Performance", i: "󰓅" }
            ]
            delegate: Rectangle {
                required property var modelData
                readonly property bool sel: cc.powerProfile === modelData.id
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                radius: 13
                color: sel ? Theme.primary : Theme.ccCardBg
                border.width: 1
                border.color: sel ? Theme.ccActiveBorder : Theme.ccCardBorder
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.i; font.family: Theme.fontFamily; font.pixelSize: 18; color: sel ? Theme.fgOnPrimary : Theme.fg }
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 11; color: sel ? Theme.fgOnPrimary : Theme.fg }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.setProfile(modelData.id) }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [
                { l: "Lock", i: "󰌾", c: "qs ipc call lock lock", d: false },
                { l: "Log Out", i: "󰍃", c: "if [ -n \"${HYPRLAND_INSTANCE_SIGNATURE:-}\" ] && command -v hyprctl >/dev/null 2>&1; then hyprctl dispatch 'hl.dsp.exit()'; else loginctl terminate-session \"${XDG_SESSION_ID:-}\" 2>/dev/null || loginctl terminate-user \"$USER\"; fi", d: false },
                { l: "Reboot", i: "󰜉", c: "systemctl reboot", d: false },
                { l: "Shutdown", i: "󰐥", c: "systemctl poweroff", d: true }
            ]
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 68
                radius: 13
                color: am.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                border.width: 1
                border.color: modelData.d ? Theme.error : Theme.ccCardBorder
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.i; font.family: Theme.fontFamily; font.pixelSize: 18; color: modelData.d ? Theme.error : Theme.fg }
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.l; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
                }
                MouseArea {
                    id: am
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        cc.open = false
                        Quickshell.execDetached(["sh", "-c", modelData.c])
                    }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}

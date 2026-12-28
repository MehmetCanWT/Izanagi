import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    SurfaceCard {
        padH: Theme.padLg
        padV: Theme.padMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceMd

            Text {
                text: (root.cc.batStatus === "Charging" || root.cc.batStatus === "Full") ? "󰚥" : "󰁹"
                font.family: Theme.fontFamily
                font.pixelSize: 24
                color: Theme.primary
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: root.cc.batPct >= 0 ? "Battery " + root.cc.batPct + "%" : "AC Power"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLg
                    font.bold: true
                    color: Theme.fg
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: root.cc.batStatus || "Unknown"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: Theme.fgDim
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }

            TogglePill {
                active: root.cc.caffeineOn
                activeText: "AWAKE"
                inactiveText: "IDLE"
                pillWidth: 58
                onToggled: root.cc.toggleCaffeine()
            }
        }
    }

    SectionLabel { text: "POWER PROFILE" }

    GridLayout {
        Layout.fillWidth: true
        columns: width < 300 ? 1 : 3
        rowSpacing: Theme.spaceSm
        columnSpacing: Theme.spaceSm

        Repeater {
            model: [
                { id: "power-saver", l: "Saver", i: "󰌪" },
                { id: "balanced", l: "Balanced", i: "󰾅" },
                { id: "performance", l: "Performance", i: "󰓅" }
            ]
            delegate: ActionTile {
                required property var modelData
                Layout.preferredWidth: 1
                icon: modelData.i
                label: modelData.l
                active: root.cc.powerProfile === modelData.id
                padV: Theme.padMd
                onClicked: root.cc.setProfile(modelData.id)
            }
        }
    }

    SectionLabel { text: "SESSION ACTIONS" }

    GridLayout {
        Layout.fillWidth: true
        columns: width < 340 ? 2 : 4
        rowSpacing: Theme.spaceSm
        columnSpacing: Theme.spaceSm

        Repeater {
            model: [
                { l: "Lock", i: "󰌾", c: "pidof hyprlock || hyprlock", d: false },
                { l: "Log Out", i: "󰍃", c: "if [ -n \"${HYPRLAND_INSTANCE_SIGNATURE:-}\" ] && command -v hyprctl >/dev/null 2>&1; then hyprctl dispatch 'hl.dsp.exit()'; else loginctl terminate-session \"${XDG_SESSION_ID:-}\" 2>/dev/null || loginctl terminate-user \"$USER\"; fi", d: false },
                { l: "Reboot", i: "󰜉", c: "systemctl reboot", d: false },
                { l: "Shutdown", i: "󰐥", c: "systemctl poweroff", d: true }
            ]
            delegate: ActionTile {
                required property var modelData
                Layout.preferredWidth: 1
                icon: modelData.i
                label: modelData.l
                danger: modelData.d
                padV: Theme.padMd
                onClicked: {
                    root.cc.open = false
                    Quickshell.execDetached(["sh", "-c", modelData.c])
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    readonly property int devCount: root.cc.btList ? root.cc.btList.length : 0

    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceMd

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusSm + 2
                color: root.cc.btPowered ? Theme.primaryContainer : Theme.surfaceContainerHighest

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.cc.btPowered ? "󰂯" : "󰂲"
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    color: root.cc.btPowered ? Theme.primary : Theme.fgDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: root.cc.btPowered ? "Bluetooth On" : "Bluetooth Off"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                Text {
                    text: root.cc.btPowered
                        ? (root.cc.btScanning ? "Scanning devices..." : root.devCount + " device(s) listed")
                        : "Radio disabled"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.fgDim
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
            }

            PillButton {
                text: root.cc.btScanning ? "..." : "Scan"
                minHeight: 28
                onClicked: {
                    Quickshell.execDetached(["bluetoothctl", "--timeout", "4", "scan", "on"])
                    root.cc.scanBt()
                }
            }

            TogglePill {
                active: root.cc.btPowered
                onToggled: root.cc.toggleBt()
            }
        }
    }

    SurfaceCard {
        visible: root.devCount === 0
        padH: Theme.padLg
        padV: Theme.padLg + 6
        contentSpacing: Theme.spaceSm

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.cc.btPowered ? "󰂯" : "󰂲"
            font.family: Theme.iconFont
            font.pixelSize: 34
            color: Theme.fgDim
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.cc.btPowered ? (root.cc.btScanning ? "Scanning devices..." : "No Bluetooth devices") : "Bluetooth is turned off"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.bold: true
            color: Theme.fg
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.cc.btPowered ? "Tap Scan to discover nearby devices" : "Toggle Bluetooth on to manage devices"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
            wrapMode: Text.WordWrap
        }
    }

    Repeater {
        model: root.cc.btList
        delegate: SurfaceCard {
            required property var modelData
            padH: Theme.padMd
            padV: Theme.padSm
            radius: Theme.radiusMd - 1
            interactive: true
            active: modelData.connected
            baseColor: modelData.connected ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.20) : Theme.ccCardBg
            onClicked: root.cc.runCmd("bluetoothctl " + (modelData.connected ? "disconnect " : "connect ") + modelData.mac)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceMd

                Text {
                    text: "󰂯"
                    font.family: Theme.iconFont
                    font.pixelSize: 15
                    color: modelData.connected ? Theme.primary : Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: modelData.name
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: modelData.connected ? Theme.primary : Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}

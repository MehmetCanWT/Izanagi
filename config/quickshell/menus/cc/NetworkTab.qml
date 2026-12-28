import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    readonly property int netCount: root.cc.wifiList ? root.cc.wifiList.length : 0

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
                color: root.cc.wifiConnected ? Theme.primaryContainer : Theme.surfaceContainerHighest

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.cc.wifiRadio ? "󰤨" : "󰤭"
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    color: root.cc.wifiConnected ? Theme.primary : Theme.fgDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: root.cc.wifiConnected ? root.cc.wifiSsid : (root.cc.wifiRadio ? "Disconnected" : "WiFi Off")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                Text {
                    text: root.cc.wifiConnected
                        ? ("Connected · " + root.netCount + " available")
                        : (root.cc.wifiRadio ? (root.cc.wifiScanning ? "Scanning networks..." : root.netCount + " network(s) found") : "Radio disabled")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.fgDim
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
            }

            PillButton {
                text: root.cc.wifiScanning ? "..." : "Scan"
                minHeight: 28
                onClicked: root.cc.scanWifi()
            }

            TogglePill {
                active: root.cc.wifiRadio
                onToggled: root.cc.toggleWifi()
            }
        }
    }

    SurfaceCard {
        visible: root.netCount === 0
        padH: Theme.padLg
        padV: Theme.padLg + 6
        contentSpacing: Theme.spaceSm

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.cc.wifiRadio ? "󰤨" : "󰤭"
            font.family: Theme.iconFont
            font.pixelSize: 34
            color: Theme.fgDim
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.cc.wifiRadio ? (root.cc.wifiScanning ? "Scanning networks..." : "No networks found") : "WiFi is turned off"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.bold: true
            color: Theme.fg
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.cc.wifiRadio ? "Tap Scan to search nearby access points" : "Toggle WiFi on to discover networks"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
            wrapMode: Text.WordWrap
        }
    }

    Repeater {
        model: root.cc.wifiList
        delegate: SurfaceCard {
            required property var modelData
            padH: Theme.padMd
            padV: Theme.padSm
            radius: Theme.radiusMd - 1
            interactive: true
            active: modelData.active
            baseColor: modelData.active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.20) : Theme.ccCardBg
            onClicked: {
                const s = modelData.ssid.replace(/'/g, "'\\''")
                root.cc.runCmd(modelData.active ? `nmcli connection down id '${s}'` : `nmcli dev wifi connect '${s}'`)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceMd

                Text {
                    text: "󰤨"
                    font.family: Theme.iconFont
                    font.pixelSize: 15
                    color: modelData.active ? Theme.primary : Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: modelData.ssid
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: modelData.signal + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    visible: modelData.sec.length > 0
                    text: "󰌾"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontMd
                    color: Theme.fgDim
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}

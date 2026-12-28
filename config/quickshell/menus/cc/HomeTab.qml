import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    // User / Host Hero Card
    ClippingRectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(128, heroCol.implicitHeight + Theme.padLg * 2)
        radius: Theme.radiusMd + 2
        color: Theme.ccCardBg
        contentUnderBorder: true
        border.width: 1
        border.color: Theme.ccCardBorder

        Image {
            anchors.fill: parent
            visible: root.cc.wallpaperPath.length > 0
            source: root.cc.wallpaperPath ? ("file://" + root.cc.wallpaperPath) : ""
            sourceSize: Qt.size(540, 180)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.86) }
                GradientStop { position: 0.56; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.48) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.16) }
            }
        }

        ColumnLayout {
            id: heroCol
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: Theme.padLg + 4
                rightMargin: Theme.padLg
            }
            spacing: 3

            Text {
                text: root.cc.userName
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXl
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Text {
                text: root.cc.userName + (root.cc.hostName ? "@" + root.cc.hostName : "")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Item { Layout.preferredHeight: 4 }

            Text {
                visible: root.cc.uptimeText.length > 0
                text: "Uptime · " + root.cc.uptimeText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Text {
                text: "Quickshell · " + root.cc.wmText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Text {
                visible: root.cc.kernelText.length > 0
                text: root.cc.kernelText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
        }
    }

    GridLayout {
        id: mainGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: width < 420 ? 1 : 2
        rowSpacing: Theme.spaceMd
        columnSpacing: Theme.spaceMd

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: mainGrid.columns === 1 ? mainGrid.width : Math.round(mainGrid.width * 0.56)
            Layout.fillHeight: true
            spacing: Theme.spaceMd

            // Media card (balanced full-height layout with large cover art & pill controls)
            Rectangle {
                id: mediaCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 132
                radius: Theme.radiusMd + 2
                color: Theme.ccCardBg
                border.width: 1
                border.color: Theme.ccCardBorder
                clip: true

                Image {
                    anchors.fill: parent
                    visible: root.cc.mediaArt.length > 0
                    source: root.cc.mediaArt
                    sourceSize: Qt.size(320, 180)
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.14
                    asynchronous: true
                    cache: true
                }

                RowLayout {
                    anchors { fill: parent; margins: Theme.padMd }
                    spacing: Theme.spaceMd

                    ClippingRectangle {
                        Layout.preferredWidth: Math.max(80, Math.min(104, mediaCard.height - Theme.padMd * 2))
                        Layout.preferredHeight: Math.max(80, Math.min(104, mediaCard.height - Theme.padMd * 2))
                        Layout.alignment: Qt.AlignVCenter
                        radius: Theme.radiusMd
                        color: Theme.surfaceContainerHighest
                        contentUnderBorder: true
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)

                        Image {
                            anchors.fill: parent
                            visible: root.cc.mediaArt.length > 0
                            source: root.cc.mediaArt
                            sourceSize: Qt.size(256, 256)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.cc.mediaArt
                            text: "󰎆"
                            font.family: Theme.fontFamily
                            font.pixelSize: 34
                            color: Theme.primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        spacing: 4

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            text: root.cc.mediaTitle || "Not Playing"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontLg
                            font.bold: true
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            text: root.cc.mediaArtist || "No active player"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            color: Theme.primary
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            visible: root.cc.mediaStatus.length > 0
                            text: root.cc.mediaStatus + " · " + root.cc.mediaPos + " / " + root.cc.mediaLen
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            color: Theme.fgDim
                        }

                        RowLayout {
                            visible: root.cc.mediaStatus.length > 0
                            Layout.topMargin: 6
                            spacing: 10

                            Repeater {
                                model: [
                                    { g: "󰒮", c: "previous", primary: false },
                                    { g: root.cc.mediaStatus === "Playing" ? "󰏤" : "󰐊", c: "play-pause", primary: true },
                                    { g: "󰒭", c: "next", primary: false }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.preferredWidth: modelData.primary ? 34 : 28
                                    Layout.preferredHeight: modelData.primary ? 34 : 28
                                    radius: width / 2
                                    color: modelData.primary ? Theme.primary : (mctlMa.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer)
                                    border.width: modelData.primary ? 0 : 1
                                    border.color: Theme.outlineVariant

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.g
                                        font.family: Theme.fontFamily
                                        font.pixelSize: modelData.primary ? 15 : 13
                                        color: modelData.primary ? Theme.fgOnPrimary : Theme.fg
                                    }

                                    MouseArea {
                                        id: mctlMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.cc.runCmd("playerctl -i kdeconnect " + modelData.c)
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }

            // Clock + quick metrics card
            SurfaceCard {
                padH: Theme.padLg - 2
                padV: Theme.padMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceMd

                    Text {
                        text: root.cc.timeLocale.toString(root.cc.nowDate, "HH:mm")
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                        font.bold: true
                        color: Theme.primary
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 3

                        Text {
                            text: root.cc.timeLocale.toString(root.cc.nowDate, "dddd, dd-MM-yyyy")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            font.weight: Font.Medium
                            color: Theme.fg
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        Text {
                            text: `󰕾 ${root.cc.volPct}%  󰖨 ${root.cc.brightPct}%` + (root.cc.batPct >= 0 ? `  󰁹 ${root.cc.batPct}%` : "")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            color: Theme.fgDim
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        // 2x3 Quick Toggle Grid
        GridLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: mainGrid.columns === 1 ? mainGrid.width : Math.round(mainGrid.width * 0.44)
            Layout.fillHeight: true
            columns: 2
            rowSpacing: Theme.spaceSm
            columnSpacing: Theme.spaceSm

            Repeater {
                model: [
                    { icon: !root.cc.wifiRadio ? "󰤭" : (root.cc.wifiConnected ? "󰤨" : "󰤩"), label: !root.cc.wifiRadio ? "WiFi Off" : (root.cc.wifiSsid || "WiFi"), active: root.cc.wifiRadio && root.cc.wifiConnected, id: "wifi" },
                    { icon: "󰅶", label: "Caffeine", active: root.cc.caffeineOn, id: "caffeine" },
                    { icon: root.cc.btPowered ? "󰂯" : "󰂲", label: "Bluetooth", active: root.cc.btPowered, id: "bt" },
                    { icon: "󰖔", label: "Night Light", active: root.cc.nightLightOn, id: "nl" },
                    { icon: root.cc.dndOn ? "󰂛" : "󰂜", label: "DND", active: root.cc.dndOn, id: "dnd" },
                    { icon: root.cc.powerProfile === "performance" ? "󰓅" : (root.cc.powerProfile === "power-saver" ? "󰌪" : "󰾅"), label: root.cc.powerProfile === "performance" ? "Performance" : (root.cc.powerProfile === "power-saver" ? "Saver" : "Balanced"), active: root.cc.powerProfile === "performance", id: "pp" }
                ]
                delegate: ActionTile {
                    required property var modelData
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    icon: modelData.icon
                    label: modelData.label
                    active: modelData.active
                    usePrimaryGradient: true
                    padH: Theme.padXs + 2
                    padV: Theme.padSm
                    onClicked: (m) => {
                        const id = modelData.id
                        if (m.button === Qt.RightButton) {
                            if (id === "wifi") { root.cc.activeTab = "network"; root.cc.scanWifi() }
                            else if (id === "bt") { root.cc.activeTab = "bluetooth"; root.cc.scanBt() }
                            else if (id === "nl") root.cc.activeTab = "display"
                            else if (id === "dnd") root.cc.activeTab = "notifications"
                            else if (id === "pp") root.cc.activeTab = "power"
                            return
                        }
                        if (id === "wifi") root.cc.toggleWifi()
                        else if (id === "caffeine") root.cc.toggleCaffeine()
                        else if (id === "bt") root.cc.toggleBt()
                        else if (id === "nl") root.cc.setNightLight(!root.cc.nightLightOn, root.cc.nightTemp)
                        else if (id === "dnd") { if (root.cc.notifRef) root.cc.notifRef.dnd = !root.cc.notifRef.dnd; else root.cc.dndOn = !root.cc.dndOn }
                        else if (id === "pp") root.cc.cycleProfile()
                    }
                }
            }
        }
    }
}

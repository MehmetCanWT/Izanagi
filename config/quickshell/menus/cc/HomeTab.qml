import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../.."

ColumnLayout {
    required property var cc
    spacing: 10

    ClippingRectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 152
        radius: 14
        color: Theme.ccCardBg
        contentUnderBorder: true
        border.width: 1
        border.color: Theme.ccCardBorder

        Image {
            anchors.fill: parent
            visible: cc.wallpaperPath.length > 0
            source: cc.wallpaperPath ? ("file://" + cc.wallpaperPath) : ""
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
                GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.84) }
                GradientStop { position: 0.56; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.46) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.16) }
            }
        }
        ColumnLayout {
            anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
            spacing: 3
            Text { text: cc.userName; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true; color: Theme.fg }
            Text { text: cc.userName + (cc.hostName ? "@" + cc.hostName : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
            Item { Layout.preferredHeight: 4 }
            Text { text: cc.uptimeText ? "Uptime - " + cc.uptimeText : ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
            Text { text: "Quickshell"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
            Text { text: cc.wmText + (cc.kernelText ? " · " + cc.kernelText : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 10

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 266
            Layout.fillHeight: true
            spacing: 10

            // Media card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.ccCardBg
                border.width: 1
                border.color: Theme.ccCardBorder

                RowLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 12
                    ClippingRectangle {
                        Layout.preferredWidth: 78
                        Layout.preferredHeight: 78
                        radius: 11
                        color: Theme.surfaceContainerHigh
                        contentUnderBorder: true
                        border.width: 1
                        border.color: Theme.ccCardBorder
                        Image {
                            anchors.fill: parent
                            visible: cc.mediaArt.length > 0
                            source: cc.mediaArt
                            sourceSize: Qt.size(160, 160)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !cc.mediaArt
                            text: "󰎆"
                            font.family: Theme.fontFamily
                            font.pixelSize: 28
                            color: Theme.fgDim
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: cc.mediaTitle || "Not Playing"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: cc.mediaArtist || "No active player"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                        Text { visible: cc.mediaStatus.length > 0; text: cc.mediaStatus + " · " + cc.mediaPos + " / " + cc.mediaLen; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                        RowLayout {
                            visible: cc.mediaStatus.length > 0
                            Layout.topMargin: 2
                            spacing: 12
                            Repeater {
                                model: [
                                    { g: "󰒮", c: "previous", col: Theme.fg },
                                    { g: cc.mediaStatus === "Playing" ? "󰏤" : "󰐊", c: "play-pause", col: Theme.primary },
                                    { g: "󰒭", c: "next", col: Theme.fg }
                                ]
                                delegate: Text {
                                    required property var modelData
                                    text: modelData.g
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 16
                                    color: modelData.col
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.runCmd("playerctl -i kdeconnect " + modelData.c) }
                                }
                            }
                        }
                    }
                }
            }

            // Clock card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 80
                radius: 14
                color: Theme.ccCardBg
                border.width: 1
                border.color: Theme.ccCardBorder

                RowLayout {
                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                    spacing: 14
                    Text { text: cc.timeLocale.toString(cc.nowDate, "HH:mm"); font.family: Theme.fontFamily; font.pixelSize: 28; font.bold: true; color: Theme.primary }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text { text: cc.timeLocale.toString(cc.nowDate, "dddd, dd-MM-yyyy"); font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fg }
                        Text { text: `󰕾 ${cc.volPct}%  󰖨 ${cc.brightPct}%` + (cc.batPct >= 0 ? `  󰁹 ${cc.batPct}%` : ""); font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                    }
                }
            }
        }

        // 2x3 Quick Toggle Grid
        GridLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 196
            Layout.fillHeight: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: [
                    { icon: !cc.wifiRadio ? "󰤭" : (cc.wifiConnected ? "󰤨" : "󰤩"), label: !cc.wifiRadio ? "WiFi Off" : (cc.wifiSsid || "WiFi"), active: cc.wifiRadio && cc.wifiConnected, id: "wifi" },
                    { icon: "󰅶", label: "Caffeine", active: cc.caffeineOn, id: "caffeine" },
                    { icon: cc.btPowered ? "󰂯" : "󰂲", label: "Bluetooth", active: cc.btPowered, id: "bt" },
                    { icon: "󰖔", label: "Night Light", active: cc.nightLightOn, id: "nl" },
                    { icon: cc.dndOn ? "󰂛" : "󰂜", label: "DND", active: cc.dndOn, id: "dnd" },
                    { icon: cc.powerProfile === "performance" ? "󰓅" : (cc.powerProfile === "power-saver" ? "󰌪" : "󰾅"), label: cc.powerProfile === "performance" ? "Performance" : (cc.powerProfile === "power-saver" ? "Saver" : "Balanced"), active: cc.powerProfile === "performance", id: "pp" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 13
                    color: tm.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                    border.width: 1
                    border.color: modelData.active ? Theme.ccActiveBorder : Theme.ccCardBorder

                    Rectangle {
                        anchors.fill: parent
                        radius: 13
                        visible: modelData.active
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Theme.ccPrimaryTop }
                            GradientStop { position: 1.0; color: Theme.primary }
                        }
                        border.width: 1
                        border.color: Theme.ccActiveBorder
                    }
                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 14
                        spacing: 5
                        Text { Layout.alignment: Qt.AlignHCenter; text: modelData.icon; font.family: Theme.fontFamily; font.pixelSize: 18; color: modelData.active ? Theme.fgOnPrimary : Theme.fg }
                        Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: modelData.active ? Font.DemiBold : Font.Medium; color: modelData.active ? Theme.fgOnPrimary : Theme.fg }
                    }
                    MouseArea {
                        id: tm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => {
                            const id = modelData.id
                            if (m.button === Qt.RightButton) {
                                if (id === "wifi") { cc.activeTab = "network"; cc.scanWifi() }
                                else if (id === "bt") { cc.activeTab = "bluetooth"; cc.scanBt() }
                                else if (id === "nl") cc.activeTab = "display"
                                else if (id === "dnd") cc.activeTab = "notifications"
                                else if (id === "pp") cc.activeTab = "power"
                                return
                            }
                            if (id === "wifi") cc.runCmd("nmcli radio wifi " + (cc.wifiRadio ? "off" : "on"))
                            else if (id === "caffeine") cc.toggleCaffeine()
                            else if (id === "bt") cc.runCmd("bluetoothctl power " + (cc.btPowered ? "off" : "on"))
                            else if (id === "nl") cc.setNightLight(!cc.nightLightOn, cc.nightTemp)
                            else if (id === "dnd") { if (cc.notifRef) cc.notifRef.dnd = !cc.notifRef.dnd; else cc.dndOn = !cc.dndOn }
                            else if (id === "pp") cc.cycleProfile()
                        }
                    }
                }
            }
        }
    }
}

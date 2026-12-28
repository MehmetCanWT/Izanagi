import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + Theme.barMarginTop + 2
    color: "transparent"

    property bool dndOn: false
    property int notifCount: 0
    property bool wakeLockOn: false
    property var controlCenter: null
    property var localSendMenu: null
    property var nowPlayingMenu: null

    BarStatsService { id: barStats }

    function tabForTarget(target) {
        const map = {
            calendar: "calendar",
            audio: "audio",
            brightness: "display",
            wifi: "home",
            network: "network",
            bluetooth: "bluetooth",
            battery: "power",
            notifications: "notifications",
            power: "power",
            system: "system",
            game: "game"
        }
        return map[target] || "home"
    }

    function togglePopup(target) {
        if (bar.controlCenter) bar.controlCenter.toggleMenu(bar.tabForTarget(target))
    }

    function scheduleFastRefresh() { barStats.scheduleFastRefresh() }

    // Floating disconnected pill-group top bar
    Item {
        anchors {
            fill: parent
            topMargin: Theme.barMarginTop + 2
            leftMargin: Theme.barMarginSide + 2
            rightMargin: Theme.barMarginSide + 2
        }

        // CENTER: Roman workspaces + responsive media/game island
        Row {
            anchors.centerIn: parent
            spacing: Theme.spaceSm
            z: 2

            BarWorkspaces { anchors.verticalCenter: parent.verticalCenter }

            BarIsland {
                id: barIsland
                anchors.verticalCenter: parent.verticalCenter
                maxMediaWidth: Math.max(150, Math.min(400, Math.round(bar.width * 0.24)))
                mediaOpen: !!(bar.nowPlayingMenu && bar.nowPlayingMenu.open)
                onOpenSystem: bar.togglePopup("game")
                onToggleMedia: {
                    if (bar.nowPlayingMenu) {
                        const pos = barIsland.mapToItem(bar.contentItem, barIsland.width / 2, 0).x
                        bar.nowPlayingMenu.toggleMenu(pos)
                    }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: Theme.spaceSm

            // LEFT 0: Home button (opens Control Center -> Home, crisp high-contrast pill)
            Rectangle {
                id: homeBtn
                readonly property bool homeActive: !!(bar.controlCenter && bar.controlCenter.open && bar.controlCenter.activeTab === "home")
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 15
                color: homeBtn.homeActive ? Theme.primary : (homeMa.containsMouse ? Theme.primary : Theme.primaryContainer)
                border.width: 1
                border.color: (homeBtn.homeActive || homeMa.containsMouse) ? Theme.primary : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                Behavior on color { ColorAnimation { duration: 100 } }
                Behavior on border.color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "󰋜"
                    font.family: Theme.iconFont
                    font.pixelSize: 15
                    color: (homeBtn.homeActive || homeMa.containsMouse) ? Theme.fgOnPrimary : Theme.fgOnPrimaryContainer
                }
                MouseArea {
                    id: homeMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.togglePopup("home")
                }
            }

            // LEFT 1: Clock pill
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: clkRow.implicitWidth + 22
                implicitHeight: 30
                radius: 15
                color: Theme.primary

                RowLayout {
                    id: clkRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: "󰥔"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: Theme.fgOnPrimary
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 14
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text {
                        text: barStats.timeLocale.toString(barStats.nowDate, "HH:mm · dd MMM ddd")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.DemiBold
                        color: Theme.fgOnPrimary
                        verticalAlignment: Text.AlignVCenter
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.togglePopup("calendar") }
            }

            // LEFT 2: CPU & Temp pill
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: cpuRow.implicitWidth + 20
                implicitHeight: 30
                radius: 15
                color: Theme.tertiary

                RowLayout {
                    id: cpuRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: ""
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: Theme.fgOnTertiary
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 14
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text {
                        text: barStats.cpuPct + "%" + (barStats.cpuTemp > 0 ? " · " + barStats.cpuTemp + "°C" : "")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.DemiBold
                        color: Theme.fgOnTertiary
                        verticalAlignment: Text.AlignVCenter
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.togglePopup("system") }
            }

            // LEFT 3: LocalSend pill (right of System/CPU pill; ring border indicates running state)
            Rectangle {
                id: lsBtn
                readonly property bool lsOn: !!(bar.localSendMenu && bar.localSendMenu.running)
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 15
                color: lsMa.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                border.width: lsBtn.lsOn ? 2 : 1
                border.color: lsBtn.lsOn ? Theme.gameAccent : (lsMa.containsMouse ? Theme.primary : Theme.outlineVariant)
                Behavior on color { ColorAnimation { duration: 100 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "󰒊"
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                    color: lsBtn.lsOn ? Theme.fg : Theme.fgDim
                }
                MouseArea {
                    id: lsMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) Quickshell.execDetached(["localsend"])
                        else if (bar.localSendMenu) {
                            const pos = lsBtn.mapToItem(bar.contentItem, lsBtn.width / 2, 0).x
                            bar.localSendMenu.toggleMenu(pos)
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // RIGHT 1: Tray + REC/Mic pill
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                visible: trayGroup.implicitWidth > 0
                implicitWidth: trayGroup.implicitWidth + 16
                implicitHeight: 30
                radius: 15
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.outlineVariant

                Row {
                    id: trayGroup
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        visible: barStats.recordingOn
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: recRow.implicitWidth + 12
                        implicitHeight: 20
                        radius: 10
                        color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.22)
                        border.width: 1
                        border.color: Theme.error
                        Row {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: 4
                            Rectangle { width: 6; height: 6; radius: 3; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "REC"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.bold: true; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: barStats.runAction("pkill -INT -x wf-recorder", false) }
                    }

                    Rectangle {
                        visible: barStats.micActive && !barStats.recordingOn
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        radius: 10
                        color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
                        Text { anchors.centerIn: parent; text: "󰍬"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.error }
                    }

                    BarTray { anchorWindow: bar; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            // RIGHT 2: Status capsule
            BarStatusCapsule {
                stats: barStats
                controlCenter: bar.controlCenter
                dndOn: bar.dndOn
                notifCount: bar.notifCount
                onTogglePopup: (target) => bar.togglePopup(target)
            }

            // RIGHT 3: Battery pill
            Rectangle {
                visible: barStats.batPct >= 0
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: batRow.implicitWidth + 20
                implicitHeight: 30
                radius: 15
                color: (!barStats.batCharging && barStats.batPct <= 20) ? Theme.error : Theme.secondary

                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: bar.wakeLockOn ? "󰅶" : (barStats.batCharging ? "󰚥" : (barStats.batPct <= 20 ? "󰁺" : "󰁹"))
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.fgOnSecondary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: barStats.batPct + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.DemiBold
                        color: Theme.fgOnSecondary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton && bar.controlCenter) bar.controlCenter.toggleCaffeine()
                        else bar.togglePopup("battery")
                    }
                }
            }

            // RIGHT 4: Power circle
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 15
                color: pwrMa.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.25) : Theme.surfaceContainer
                border.width: 1
                border.color: pwrMa.containsMouse ? Theme.error : Theme.outlineVariant

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "󰐥"
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                    color: pwrMa.containsMouse ? Theme.error : Theme.fg
                }
                MouseArea {
                    id: pwrMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.togglePopup("power")
                }
            }
        }
    }
}

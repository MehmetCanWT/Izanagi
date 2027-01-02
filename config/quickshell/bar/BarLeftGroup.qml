import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

RowLayout {
    id: leftGroup
    required property var stats
    required property var controlCenter
    required property var localSendMenu
    required property var barContentItem

    signal togglePopup(string target)

    spacing: Theme.spaceSm

    // Home button (opens Control Center -> Home)
    Rectangle {
        id: homeBtn
        readonly property bool homeActive: !!(leftGroup.controlCenter && leftGroup.controlCenter.open && leftGroup.controlCenter.activeTab === "home")
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 30
        Layout.preferredHeight: 30
        radius: 15
        color: (homeBtn.homeActive || homeMa.containsMouse) ? Theme.primary : Theme.primaryContainer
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
            onClicked: leftGroup.togglePopup("home")
        }
    }

    // Clock pill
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
                text: leftGroup.stats.timeLocale.toString(leftGroup.stats.nowDate, "HH:mm · dd MMM ddd")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.DemiBold
                color: Theme.fgOnPrimary
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: leftGroup.togglePopup("calendar") }
    }

    // CPU & Temp pill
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
                text: leftGroup.stats.cpuPct + "%" + (leftGroup.stats.cpuTemp > 0 ? " · " + leftGroup.stats.cpuTemp + "°C" : "")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.DemiBold
                color: Theme.fgOnTertiary
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: leftGroup.togglePopup("system") }
    }

    // LocalSend pill
    Rectangle {
        id: lsBtn
        readonly property bool lsOn: !!(leftGroup.localSendMenu && leftGroup.localSendMenu.running)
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
                else if (leftGroup.localSendMenu) {
                    const pos = lsBtn.mapToItem(leftGroup.barContentItem, lsBtn.width / 2, 0).x
                    leftGroup.localSendMenu.toggleMenu(pos)
                }
            }
        }
    }
}

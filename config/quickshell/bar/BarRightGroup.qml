import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: rightGroup
    required property var anchorWindow
    required property var stats
    required property var controlCenter
    required property bool dndOn
    required property int notifCount
    required property bool wakeLockOn

    signal togglePopup(string target)

    spacing: Theme.spaceSm

    // Tray + REC/Mic pill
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
                visible: rightGroup.stats.recordingOn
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
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: rightGroup.stats.runAction("pkill -INT -x wf-recorder", false) }
            }

            Rectangle {
                visible: rightGroup.stats.micActive && !rightGroup.stats.recordingOn
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                radius: 10
                color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
                Text { anchors.centerIn: parent; text: "󰍬"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; color: Theme.error }
            }

            BarTray { anchorWindow: rightGroup.anchorWindow; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // Status capsule
    BarStatusCapsule {
        stats: rightGroup.stats
        controlCenter: rightGroup.controlCenter
        dndOn: rightGroup.dndOn
        notifCount: rightGroup.notifCount
        onTogglePopup: (target) => rightGroup.togglePopup(target)
    }

    // Battery pill
    Rectangle {
        readonly property bool isCritical: !rightGroup.stats.batCharging && rightGroup.stats.batPct <= 20
        readonly property color fgCol: isCritical ? Theme.fgOnError : Theme.fgOnSecondary
        visible: rightGroup.stats.batPct >= 0
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: batRow.implicitWidth + 20
        implicitHeight: 30
        radius: 15
        color: isCritical ? Theme.error : Theme.secondary

        Row {
            id: batRow
            anchors.centerIn: parent
            spacing: 5
            Text {
                text: rightGroup.wakeLockOn ? "󰅶" : (rightGroup.stats.batCharging ? "󰚥" : (rightGroup.stats.batPct <= 20 ? "󰁺" : "󰁹"))
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: parent.parent.fgCol
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: rightGroup.stats.batPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.DemiBold
                color: parent.parent.fgCol
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton && rightGroup.controlCenter) rightGroup.controlCenter.toggleCaffeine()
                else rightGroup.togglePopup("battery")
            }
        }
    }

    // Power circle
    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 30
        Layout.preferredHeight: 30
        radius: 15
        color: pwrMa.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.25) : Theme.surfaceContainer
        border.width: 1
        border.color: pwrMa.containsMouse ? Theme.error : Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: 100 } }
        Behavior on border.color { ColorAnimation { duration: 100 } }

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
            onClicked: rightGroup.togglePopup("power")
        }
    }
}

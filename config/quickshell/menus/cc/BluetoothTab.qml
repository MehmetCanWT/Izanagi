import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: cc.btPowered ? "Bluetooth On" : "Bluetooth Off"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: Theme.fg
            Layout.fillWidth: true
        }
        Rectangle {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 26
            radius: 8
            color: Theme.ccCardBg
            border.width: 1
            border.color: Theme.ccCardBorder
            Text { anchors.centerIn: parent; text: cc.btScanning ? "..." : "Scan"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Quickshell.execDetached(["bluetoothctl", "--timeout", "4", "scan", "on"])
                    cc.scanBt()
                }
            }
        }
        TogglePill { active: cc.btPowered; onToggled: cc.runCmd("bluetoothctl power " + (cc.btPowered ? "off" : "on")) }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: cc.btList
        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 42
            radius: 11
            color: modelData.connected ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.ccCardBg
            border.width: 1
            border.color: modelData.connected ? Theme.primary : Theme.ccCardBorder

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 10
                Text { text: "󰂯"; font.family: Theme.fontFamily; font.pixelSize: 15; color: modelData.connected ? Theme.primary : Theme.fgDim }
                Text { text: modelData.name; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                Text { text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : ""); font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: cc.runCmd("bluetoothctl " + (modelData.connected ? "disconnect " : "connect ") + modelData.mac)
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: cc.wifiConnected ? "Connected: " + cc.wifiSsid : (cc.wifiRadio ? "Disconnected" : "WiFi Off")
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: Theme.fg
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
        Rectangle {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 26
            radius: 8
            color: Theme.ccCardBg
            border.width: 1
            border.color: Theme.ccCardBorder
            Text { anchors.centerIn: parent; text: cc.wifiScanning ? "..." : "Scan"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.scanWifi() }
        }
        TogglePill { active: cc.wifiRadio; onToggled: cc.runCmd("nmcli radio wifi " + (cc.wifiRadio ? "off" : "on")) }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: cc.wifiList
        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 42
            radius: 11
            color: modelData.active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.ccCardBg
            border.width: 1
            border.color: modelData.active ? Theme.primary : Theme.ccCardBorder

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 10
                Text { text: "󰤨"; font.family: Theme.fontFamily; font.pixelSize: 15; color: modelData.active ? Theme.primary : Theme.fgDim }
                Text { text: modelData.ssid; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                Text { text: modelData.signal + "%"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                Text { visible: modelData.sec.length > 0; text: "󰌾"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const s = modelData.ssid.replace(/'/g, "'\\''")
                    cc.runCmd(modelData.active ? `nmcli connection down id '${s}'` : `nmcli dev wifi connect '${s}'`)
                }
            }
        }
    }
}

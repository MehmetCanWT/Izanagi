import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 12

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 92
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 16 }
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Text { text: "󰖨  Brightness"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                Text { text: cc.brightPct + "%"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim }
            }
            SliderBar {
                minValue: 1
                maxValue: 100
                value: cc.brightPct
                fillColor: Theme.primary
                onMoved: (v) => cc.setBrightness(v)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 152
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 16 }
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Text { text: "󰖔  Blue Light Filter"; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                Text { text: cc.nightLightOn ? cc.nightTemp + "K" : "Off · " + cc.nightTemp + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: cc.nightLightOn ? Theme.primary : Theme.fgDim }
                TogglePill { active: cc.nightLightOn; onToggled: cc.setNightLight(!cc.nightLightOn, cc.nightTemp) }
            }
            SliderBar {
                minValue: 2000
                maxValue: 6500
                value: cc.nightTemp
                fillColor: Theme.tertiary
                onMoved: (v) => cc.setNightLight(true, v)
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [2700, 3500, 4500, 5500]
                    delegate: Rectangle {
                        required property int modelData
                        readonly property bool sel: cc.nightLightOn && Math.abs(cc.nightTemp - modelData) <= 50
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 9
                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: sel ? Theme.ccActiveBorder : Theme.ccCardBorder
                        Text { anchors.centerIn: parent; text: modelData + "K"; font.family: Theme.fontFamily; font.pixelSize: 11; color: sel ? Theme.fgOnPrimary : Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.setNightLight(true, modelData) }
                    }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}

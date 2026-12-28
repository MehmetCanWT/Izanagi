import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: capsule
    required property var stats
    required property var controlCenter
    required property bool dndOn
    required property int notifCount
    signal togglePopup(string target)

    Layout.alignment: Qt.AlignVCenter
    implicitWidth: statusRow.implicitWidth + 16
    implicitHeight: 30
    radius: 15
    color: Theme.surfaceContainer
    border.width: 1
    border.color: Theme.outlineVariant

    Row {
        id: statusRow
        anchors.centerIn: parent
        spacing: 4

        BarSlot {
            hPad: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    capsule.stats.volMuted = !capsule.stats.volMuted
                    capsule.stats.runAction("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", false)
                } else {
                    capsule.togglePopup("audio")
                }
            }
            onWheeled: (wheel) => {
                if (wheel.angleDelta.y > 0) {
                    capsule.stats.volPct = Math.min(100, capsule.stats.volPct + 5)
                    capsule.stats.runAction("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", false)
                } else {
                    capsule.stats.volPct = Math.max(0, capsule.stats.volPct - 5)
                    capsule.stats.runAction("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", false)
                }
            }
            Text {
                text: capsule.stats.volMuted ? "󰖁" : (capsule.stats.volPct === 0 ? "󰕿" : (capsule.stats.volPct < 50 ? "󰖀" : "󰕾"))
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: capsule.stats.volMuted ? Theme.fgDim : Theme.fg
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: capsule.stats.volPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: capsule.stats.volMuted ? Theme.fgDim : Theme.fg
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        BarSlot {
            hPad: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton && capsule.controlCenter) {
                    capsule.controlCenter.setNightLight(!capsule.controlCenter.nightLightOn, capsule.controlCenter.nightTemp)
                } else {
                    capsule.togglePopup("brightness")
                }
            }
            onWheeled: (wheel) => {
                if (wheel.angleDelta.y > 0) {
                    capsule.stats.brightPct = Math.min(100, capsule.stats.brightPct + 5)
                    capsule.stats.runAction("brightnessctl -q set +5%", false)
                } else {
                    capsule.stats.brightPct = Math.max(1, capsule.stats.brightPct - 5)
                    capsule.stats.runAction("m=$(($(brightnessctl m)/100)); [ $m -lt 1 ] && m=1; brightnessctl -q --min-value=$m set 5%-", false)
                }
            }
            Text {
                text: capsule.stats.brightPct <= 33 ? "󰃞" : (capsule.stats.brightPct <= 66 ? "󰃟" : "󰖨")
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: Theme.fg
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        BarSlot {
            hPad: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    if (capsule.controlCenter) capsule.controlCenter.toggleWifi()
                    else capsule.stats.runAction("nmcli radio wifi " + (capsule.stats.wifiRadio ? "off" : "on"), true)
                    capsule.stats.scheduleSlowRefresh()
                } else if (mouse.button === Qt.MiddleButton) {
                    capsule.togglePopup("network")
                } else {
                    capsule.togglePopup("wifi")
                }
            }
            Text {
                text: !capsule.stats.wifiRadio ? "󰤭" : (capsule.stats.wifiOn ? "󰤨" : "󰤩")
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: (capsule.stats.wifiRadio && capsule.stats.wifiOn) ? Theme.fg : Theme.fgDim
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        BarSlot {
            hPad: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    if (capsule.controlCenter) capsule.controlCenter.toggleBt()
                    else capsule.stats.runAction("bluetoothctl power " + (capsule.stats.btOn ? "off" : "on"), true)
                    capsule.stats.scheduleSlowRefresh()
                } else {
                    capsule.togglePopup("bluetooth")
                }
            }
            Text {
                text: capsule.stats.btOn ? "󰂯" : "󰂲"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: capsule.stats.btOn ? Theme.fg : Theme.fgDim
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        BarSlot {
            hPad: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton && capsule.controlCenter) {
                    if (capsule.controlCenter.notifRef) capsule.controlCenter.notifRef.dnd = !capsule.controlCenter.notifRef.dnd
                    else capsule.controlCenter.dndOn = !capsule.controlCenter.dndOn
                } else {
                    capsule.togglePopup("notifications")
                }
            }
            Item {
                width: 16
                height: 16
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.centerIn: parent
                    text: capsule.dndOn ? "󰂛" : "󰂜"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: capsule.dndOn ? Theme.primary : Theme.fg
                }
                Rectangle {
                    visible: capsule.notifCount > 0 && !capsule.dndOn
                    anchors { top: parent.top; right: parent.right }
                    width: 5
                    height: 5
                    radius: 3
                    color: Theme.primary
                }
            }
        }
    }
}

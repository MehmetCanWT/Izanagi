import QtQuick
import QtQuick.Layouts
import "../.."

RowLayout {
    id: ctl
    required property bool isPlaying
    required property bool canGoPrevious
    required property bool canTogglePlaying
    required property bool canGoNext
    signal commandTriggered(string cmd)

    Layout.alignment: Qt.AlignHCenter
    Layout.topMargin: 2
    spacing: 14

    Repeater {
        model: [
            { icon: "󰒮", act: "previous", primary: false, enabled: ctl.canGoPrevious },
            { icon: ctl.isPlaying ? "󰏤" : "󰐊", act: "play-pause", primary: true, enabled: ctl.canTogglePlaying },
            { icon: "󰒭", act: "next", primary: false, enabled: ctl.canGoNext }
        ]
        delegate: Rectangle {
            required property var modelData
            readonly property int sz: modelData.primary ? 46 : 36
            Layout.preferredWidth: sz
            Layout.preferredHeight: sz
            Layout.alignment: Qt.AlignVCenter
            radius: sz / 2
            opacity: modelData.enabled ? 1.0 : 0.42
            color: modelData.primary
                ? (ctlMa.containsMouse && modelData.enabled ? Theme.ccPrimaryTop : Theme.primary)
                : (ctlMa.containsMouse && modelData.enabled ? Theme.surfaceContainerHighest : Theme.ccCardBg)
            border.width: modelData.primary ? 0 : 1
            border.color: Theme.ccCardBorder
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData.icon
                font.family: Theme.iconFont
                font.pixelSize: modelData.primary ? 18 : 15
                color: modelData.primary ? Theme.fgOnPrimary : Theme.fg
            }

            MouseArea {
                id: ctlMa
                anchors.fill: parent
                enabled: modelData.enabled
                hoverEnabled: true
                cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: ctl.commandTriggered(modelData.act)
            }
        }
    }
}

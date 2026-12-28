import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: btn
    property string text: ""
    property string icon: ""
    property bool active: false
    property bool danger: false
    property bool interactive: true
    property int hPad: Theme.padSm
    property int vPad: 5
    property int minHeight: 28
    property int fontSize: Theme.fontSm
    property color activeBg: Theme.primary
    property color activeFg: Theme.fgOnPrimary
    property color activeBorder: Theme.primary
    signal clicked()

    implicitWidth: row.implicitWidth + hPad * 2
    implicitHeight: Math.max(minHeight, row.implicitHeight + vPad * 2)
    Layout.minimumWidth: 0
    Layout.alignment: Qt.AlignVCenter
    radius: Theme.radiusSm + 1
    color: active
        ? activeBg
        : (interactive && ma.containsMouse ? Theme.ccCardHoverBg : Theme.surfaceContainerHigh)
    border.width: 1
    border.color: active ? activeBorder : (danger ? Theme.error : Theme.ccCardBorder)

    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    RowLayout {
        id: row
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: btn.hPad
            rightMargin: btn.hPad
        }
        spacing: 6

        Item { Layout.fillWidth: true }

        Text {
            visible: btn.icon.length > 0
            text: btn.icon
            font.family: Theme.fontFamily
            font.pixelSize: btn.fontSize + 1
            color: btn.active ? btn.activeFg : (btn.danger ? Theme.error : Theme.primary)
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: btn.text.length > 0
            text: btn.text
            font.family: Theme.fontFamily
            font.pixelSize: btn.fontSize
            font.weight: btn.active ? Font.DemiBold : Font.Medium
            color: btn.active ? btn.activeFg : (btn.danger ? Theme.error : Theme.fg)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            Layout.maximumWidth: Math.max(12, btn.width - btn.hPad * 2 - (btn.icon.length > 0 ? 22 : 0))
            Layout.alignment: Qt.AlignVCenter
        }

        Item { Layout.fillWidth: true }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: btn.interactive
        visible: btn.interactive
        hoverEnabled: btn.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}

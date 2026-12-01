import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: pill
    property bool active: false
    property string activeText: "ON"
    property string inactiveText: "OFF"
    property int pillWidth: 48
    property int pillHeight: 24
    property color activeColor: Theme.accent
    property color inactiveColor: Theme.surfaceContainerHigh
    property color activeTextColor: Theme.onPrimary
    property color inactiveTextColor: "#ffffff"
    signal toggled()

    Layout.preferredWidth: pillWidth
    Layout.preferredHeight: pillHeight
    Layout.alignment: Qt.AlignVCenter
    radius: pillHeight / 2
    opacity: enabled ? 1.0 : 0.4
    color: active ? activeColor : inactiveColor

    Text {
        anchors.centerIn: parent
        text: pill.active ? pill.activeText : pill.inactiveText
        font.family: Theme.fontFamily
        font.pixelSize: 10
        font.bold: true
        color: pill.active ? pill.activeTextColor : pill.inactiveTextColor
    }

    MouseArea {
        anchors.fill: parent
        enabled: pill.enabled
        onClicked: pill.toggled()
    }
}

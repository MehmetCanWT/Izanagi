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
    property color activeTextColor: Theme.fgOnPrimary
    property color inactiveTextColor: Theme.fg
    signal toggled()

    implicitWidth: Math.max(pillWidth, lbl.implicitWidth + 16)
    implicitHeight: pillHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: pillHeight
    Layout.alignment: Qt.AlignVCenter
    radius: pillHeight / 2
    opacity: enabled ? 1.0 : 0.4
    color: active ? activeColor : inactiveColor
    scale: (enabled && toggleMouse.containsMouse) ? 1.04 : 1.0

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

    Text {
        id: lbl
        anchors.centerIn: parent
        text: pill.active ? pill.activeText : pill.inactiveText
        font.family: Theme.fontFamily
        font.pixelSize: 10
        font.bold: true
        color: pill.active ? pill.activeTextColor : pill.inactiveTextColor
    }

    MouseArea {
        id: toggleMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: pill.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.toggled()
    }
}

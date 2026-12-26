import QtQuick
import ".."

Item {
    id: slot
    property color hoverBg: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
    property int hPad: 5
    default property alias content: slotContent.data
    signal clicked(var mouse)
    signal wheeled(var wheel)

    implicitWidth: slotContent.implicitWidth + hPad * 2
    implicitHeight: 22

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: slotMouse.containsMouse ? slot.hoverBg : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    Row {
        id: slotContent
        anchors.centerIn: parent
        spacing: 4
    }

    MouseArea {
        id: slotMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (mouse) => slot.clicked(mouse)
        onWheel: (wheel) => slot.wheeled(wheel)
    }
}

import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: pill
    property string text: ""
    property color textColor: "#ffffff"
    property bool highlighted: false
    property int horizontalPadding: 14
    property int acceptedButtons: Qt.LeftButton
    signal clicked(var mouse)
    signal wheeled(var wheel)

    Layout.preferredWidth: label.implicitWidth + horizontalPadding
    Layout.preferredHeight: 22
    radius: 6
    color: pillMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceAlt
    border.width: highlighted ? 1 : 0
    border.color: Theme.accent
    clip: true

    Behavior on color { ColorAnimation { duration: 110 } }
    Behavior on Layout.preferredWidth { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

    Text {
        id: label
        anchors.centerIn: parent
        text: pill.text
        font.family: Theme.fontFamily
        font.pixelSize: 12
        color: pill.textColor

        Behavior on color { ColorAnimation { duration: 110 } }
    }

    MouseArea {
        id: pillMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: pill.acceptedButtons
        onClicked: (mouse) => pill.clicked(mouse)
        onWheel: (wheel) => pill.wheeled(wheel)
    }
}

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
    Layout.preferredHeight: 24
    radius: 8
    color: pillMouse.containsMouse ? Theme.panelHover : Theme.surfaceAlt
    border.width: highlighted ? 1 : 0
    border.color: Theme.panelAccent
    clip: true

    Behavior on color { ColorAnimation { duration: 110 } }

    Text {
        id: label
        anchors.centerIn: parent
        text: pill.text
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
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

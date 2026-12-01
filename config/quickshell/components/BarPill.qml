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
    color: Theme.surfaceAlt
    border.width: highlighted ? 1 : 0
    border.color: Theme.accent
    clip: true

    Text {
        id: label
        anchors.centerIn: parent
        text: pill.text
        font.family: Theme.fontFamily
        font.pixelSize: 12
        color: pill.textColor
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: pill.acceptedButtons
        onClicked: (mouse) => pill.clicked(mouse)
        onWheel: (wheel) => pill.wheeled(wheel)
    }
}

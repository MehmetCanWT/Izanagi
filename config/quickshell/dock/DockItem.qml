import QtQuick
import ".."

Item {
    id: item
    required property var anchorItem
    required property int iconSize
    required property real magScale
    property string label: ""
    property string icon: ""
    property string fallbackGlyph: "󰣆"
    property bool running: false
    property bool active: false
    property bool dimmedWhenStopped: false
    property bool accentSurface: false

    signal hoverEntered(string label, real centerX)
    signal hoverExited(string label)
    signal triggered(var mouse)

    width: iconSize
    height: iconSize
    scale: ma.containsMouse ? magScale : 1.0
    transformOrigin: Item.Bottom
    Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.45; mass: 0.25 } }

    Rectangle {
        visible: item.accentSurface
        anchors.fill: parent
        radius: 11
        color: ma.containsMouse ? Theme.primary : Theme.surfaceContainerHigh
        border.width: 1
        border.color: ma.containsMouse ? Theme.primary : Theme.outlineVariant
    }

    Image {
        visible: !item.accentSurface && item.icon.length > 0
        anchors.centerIn: parent
        width: item.iconSize - 6
        height: item.iconSize - 6
        source: item.icon
        sourceSize: Qt.size(68, 68)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        opacity: (!item.dimmedWhenStopped || item.running) ? 1.0 : 0.78
    }

    Text {
        visible: item.accentSurface || item.icon.length === 0
        anchors.centerIn: parent
        text: item.fallbackGlyph
        font.family: Theme.fontFamily
        font.pixelSize: item.accentSurface ? 20 : 24
        color: item.accentSurface
            ? (ma.containsMouse ? Theme.fgOnPrimary : Theme.fg)
            : (item.active ? Theme.primary : Theme.fg)
    }

    Rectangle {
        visible: !item.accentSurface && (item.running || item.active)
        anchors { bottom: parent.bottom; bottomMargin: -3; horizontalCenter: parent.horizontalCenter }
        width: item.active ? 10 : 5
        height: 3
        radius: 2
        color: item.active ? Theme.primary : Theme.fgDim
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onEntered: item.hoverEntered(item.label, item.mapToItem(item.anchorItem, item.width / 2, 0).x)
        onExited: item.hoverExited(item.label)
        onClicked: (m) => item.triggered(m)
    }
}

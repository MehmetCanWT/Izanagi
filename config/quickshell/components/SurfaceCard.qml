import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: card
    property int padH: Theme.padMd
    property int padV: Theme.padMd
    property int contentSpacing: Theme.spaceSm
    property bool interactive: false
    property bool active: false
    property color activeBorderColor: Theme.primary
    property color hoverColor: Theme.ccCardHoverBg
    property color baseColor: Theme.ccCardBg
    default property alias content: inner.data
    signal clicked(var mouse)

    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitWidth: inner.implicitWidth + padH * 2
    implicitHeight: inner.implicitHeight + padV * 2
    radius: Theme.radiusMd + 2
    color: (interactive && cardMouse.containsMouse) ? hoverColor : baseColor
    border.width: 1
    border.color: active ? activeBorderColor : Theme.ccCardBorder

    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    ColumnLayout {
        id: inner
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: card.padH
            rightMargin: card.padH
        }
        spacing: card.contentSpacing
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        enabled: card.interactive
        visible: card.interactive
        hoverEnabled: card.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => card.clicked(m)
    }
}

import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: tile
    property string icon: ""
    property string label: ""
    property string sublabel: ""
    property bool active: false
    property bool danger: false
    property bool interactive: true
    property int padH: Theme.padSm
    property int padV: Theme.padSm
    property int iconSize: 18
    property int labelSize: Theme.fontSm
    property int sublabelSize: 9
    property color activeBg: Theme.primary
    property color activeFg: Theme.fgOnPrimary
    property color activeSubFg: Theme.fgOnPrimary
    property color activeBorder: Theme.ccActiveBorder
    property bool usePrimaryGradient: false
    signal clicked(var mouse)

    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitWidth: col.implicitWidth + padH * 2
    implicitHeight: col.implicitHeight + padV * 2
    radius: Theme.radiusMd + 1
    color: active
        ? activeBg
        : (interactive && ma.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
    border.width: 1
    border.color: active ? activeBorder : (danger ? Theme.error : Theme.ccCardBorder)

    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    Rectangle {
        anchors.fill: parent
        radius: tile.radius
        visible: tile.active && tile.usePrimaryGradient
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.ccPrimaryTop }
            GradientStop { position: 1.0; color: Theme.primary }
        }
        border.width: 1
        border.color: tile.activeBorder
    }

    ColumnLayout {
        id: col
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: tile.padH
            rightMargin: tile.padH
        }
        spacing: Theme.spaceXs

        Text {
            visible: tile.icon.length > 0
            Layout.alignment: Qt.AlignHCenter
            text: tile.icon
            font.family: Theme.fontFamily
            font.pixelSize: tile.iconSize
            color: tile.active ? tile.activeFg : (tile.danger ? Theme.error : Theme.fg)
        }

        Text {
            visible: tile.label.length > 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: tile.label
            font.family: Theme.fontFamily
            font.pixelSize: tile.labelSize
            font.weight: tile.active ? Font.DemiBold : Font.Medium
            color: tile.active ? tile.activeFg : Theme.fg
        }

        Text {
            visible: tile.sublabel.length > 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: tile.sublabel
            font.family: Theme.fontFamily
            font.pixelSize: tile.sublabelSize
            color: tile.active ? tile.activeSubFg : Theme.fgDim
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: tile.interactive
        visible: tile.interactive
        hoverEnabled: tile.interactive
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => tile.clicked(m)
    }
}

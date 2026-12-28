import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: card
    property string title: ""
    property string value: "—"
    property string detail: ""
    property color accent: Theme.primary
    property int padH: Theme.padMd
    property int padV: Theme.padMd
    property int align: Text.AlignHCenter

    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitWidth: col.implicitWidth + padH * 2
    implicitHeight: col.implicitHeight + padV * 2
    radius: Theme.radiusMd
    color: Theme.ccCardBg
    border.width: 1
    border.color: Theme.ccCardBorder

    ColumnLayout {
        id: col
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: card.padH
            rightMargin: card.padH
        }
        spacing: Theme.spaceXs

        Text {
            text: card.title
            color: Theme.fgDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.Medium
            horizontalAlignment: card.align
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Text {
            text: card.value
            color: card.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXl
            font.bold: true
            horizontalAlignment: card.align
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Text {
            visible: card.detail.length > 0
            text: card.detail
            color: Theme.fgDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            horizontalAlignment: card.align
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }
    }
}

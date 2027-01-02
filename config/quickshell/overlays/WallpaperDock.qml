import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: dock
    required property var swatches
    required property int seedIdx
    required property bool dotsFocused

    signal swatchPicked(int index)
    signal randomizeRequested()
    signal applyRequested()

    Layout.alignment: Qt.AlignHCenter
    implicitWidth: dockRow.implicitWidth + 28
    implicitHeight: 48
    radius: 24
    color: Theme.glassElevated
    border.width: 1
    border.color: dotsFocused ? Theme.primary : Theme.outlineVariant

    RowLayout {
        id: dockRow
        anchors.centerIn: parent
        spacing: 12

        Row {
            spacing: 10
            Repeater {
                model: dock.swatches
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool sel: dock.seedIdx === index
                    readonly property bool dotFocus: sel && dock.dotsFocused
                    width: sel ? 22 : 16
                    height: sel ? 22 : 16
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData
                    border.width: dotFocus ? 3 : (sel ? 2 : 1)
                    border.color: sel ? Theme.swatchSelectedBorder : Theme.subtleBorder
                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dock.swatchPicked(index)
                    }
                }
            }
        }

        Rectangle {
            visible: dock.swatches.length > 0
            Layout.preferredWidth: 1
            Layout.preferredHeight: 20
            color: Theme.subtleBorder
        }

        Rectangle {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 16
            color: diceMa.containsMouse ? Theme.subtleHover : "transparent"
            Text {
                anchors.centerIn: parent
                text: "󰒝"
                font.family: Theme.fontFamily
                font.pixelSize: 16
                color: Theme.fg
            }
            MouseArea {
                id: diceMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: dock.randomizeRequested()
            }
        }

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 17
            color: Theme.primary
            Text {
                anchors.centerIn: parent
                text: "󰄬"
                font.family: Theme.fontFamily
                font.pixelSize: 16
                color: Theme.fgOnPrimary
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: dock.applyRequested()
            }
        }
    }
}

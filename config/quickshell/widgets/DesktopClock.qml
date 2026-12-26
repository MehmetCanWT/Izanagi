import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    PanelWindow {
        anchors { top: true; left: true }
        margins { top: 52; left: 28 }
        implicitWidth: card.implicitWidth
        implicitHeight: card.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        Rectangle {
            id: card
            implicitWidth: col.implicitWidth + 36
            implicitHeight: col.implicitHeight + 24
            radius: 22
            color: Theme.glassWidgetBg
            border.width: 1
            border.color: Theme.glassRim
            clip: true

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.glassSheenTop }
                    GradientStop { position: 0.48; color: "transparent" }
                    GradientStop { position: 1.0; color: Theme.glassSheenBot }
                }
            }

            ColumnLayout {
                id: col
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    font.family: Theme.fontFamily
                    font.pixelSize: 56
                    font.bold: true
                    color: Theme.fg
                }

                RowLayout {
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 3
                        radius: 2
                        color: Theme.glassPrimaryHi
                    }
                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, dd MMMM")
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Theme.fgDim
                    }
                }
            }
        }
    }
}

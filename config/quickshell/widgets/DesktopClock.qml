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
        implicitWidth: col.implicitWidth
        implicitHeight: col.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        ColumnLayout {
            id: col
            spacing: 2

            Text {
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.family: Theme.fontFamily
                font.pixelSize: 64
                font.bold: true
                color: Theme.isDarkPalette ? "#ffffff" : Theme.fg
                style: Text.Outline
                styleColor: Theme.isDarkPalette ? "#66000000" : "#55ffffff"
            }

            RowLayout {
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 3
                    radius: 2
                    color: Theme.primary
                }
                Text {
                    text: Qt.formatDateTime(clock.date, "dddd, dd MMMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    color: Theme.primary
                    style: Text.Outline
                    styleColor: Theme.isDarkPalette ? "#88000000" : "#66ffffff"
                }
            }
        }
    }
}

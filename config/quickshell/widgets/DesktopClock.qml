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

    readonly property var timeLocale: {
        const raw = (Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "").split(".")[0]
        return raw ? Qt.locale(raw) : Qt.locale()
    }

    PanelWindow {
        anchors { top: true; left: true }
        margins { top: Theme.barHeight + Theme.barMarginTop + 22; left: 28 }
        implicitWidth: col.implicitWidth + 12
        implicitHeight: col.implicitHeight + 8
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        ColumnLayout {
            id: col
            anchors { left: parent.left; top: parent.top; leftMargin: 4; topMargin: 2 }
            spacing: 4

            Text {
                text: timeLocale.toString(clock.date, "HH:mm")
                font.family: Theme.fontFamily
                font.pixelSize: 66
                font.bold: true
                color: Theme.isDarkPalette ? "#ffffff" : Theme.fg
                style: Text.Outline
                styleColor: Theme.isDarkPalette ? "#b3000000" : "#80ffffff"
            }

            RowLayout {
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 3
                    Layout.alignment: Qt.AlignVCenter
                    radius: 2
                    color: Theme.primary
                }
                Text {
                    text: timeLocale.toString(clock.date, "dddd, dd MMMM yyyy")
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: Theme.primary
                    style: Text.Outline
                    styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
                }
            }
        }
    }
}

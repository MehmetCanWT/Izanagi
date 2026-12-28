import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: row
    property string icon: ""
    property string label: ""
    property string valueText: ""
    property color valueColor: Theme.isDarkPalette ? "#ffffff" : Theme.fg
    property string extraText: ""
    property color extraColor: Theme.primary
    property real percent: 0
    property color barColor: Theme.primary

    Layout.fillWidth: true
    spacing: 5

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceSm

        Text {
            text: row.icon
            font.family: Theme.fontFamily
            font.pixelSize: 14
            color: row.barColor
            style: Text.Outline
            styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: row.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLg
            font.weight: Font.DemiBold
            color: Theme.isDarkPalette ? "#f2ffffff" : Theme.fg
            style: Text.Outline
            styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: row.valueText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLg
            font.bold: true
            color: row.valueColor
            style: Text.Outline
            styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: row.extraText.length > 0
            text: row.extraText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLg
            font.bold: true
            color: row.extraColor
            style: Text.Outline
            styleColor: Theme.isDarkPalette ? "#cc000000" : "#80ffffff"
            Layout.alignment: Qt.AlignVCenter
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 6
        radius: 3
        color: Theme.isDarkPalette ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.18)

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, row.percent / 100))
            height: parent.height
            radius: 3
            color: row.barColor
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
    }
}

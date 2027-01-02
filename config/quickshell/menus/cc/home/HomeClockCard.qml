import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../components"

SurfaceCard {
    id: clockCard
    required property var cc

    padH: Theme.padLg - 2
    padV: Theme.padMd

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceMd

        Text {
            text: clockCard.cc.timeLocale.toString(clockCard.cc.nowDate, "HH:mm")
            font.family: Theme.fontFamily
            font.pixelSize: 26
            font.bold: true
            color: Theme.primary
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Text {
                text: clockCard.cc.timeLocale.toString(clockCard.cc.nowDate, "dddd, dd-MM-yyyy")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Text {
                text: `󰕾 ${clockCard.cc.volPct}%  󰖨 ${clockCard.cc.brightPct}%` + (clockCard.cc.batPct >= 0 ? `  󰁹 ${clockCard.cc.batPct}%` : "")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import ".."

Text {
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontXs
    font.bold: true
    color: Theme.fgDim
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.topMargin: 2
    elide: Text.ElideRight
}

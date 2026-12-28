import QtQuick
import QtQuick.Layouts
import ".."

ListView {
    id: lyricsList
    required property var lines
    required property int activeIndex

    visible: lines.length > 0
    Layout.fillWidth: true
    Layout.preferredHeight: 154
    clip: true
    interactive: false
    model: lines
    currentIndex: activeIndex >= 0 ? activeIndex : 0
    preferredHighlightBegin: height / 2 - 15
    preferredHighlightEnd: height / 2 + 15
    highlightRangeMode: ListView.StrictlyEnforceRange
    highlightMoveDuration: 340
    spacing: 0

    delegate: Item {
        required property var modelData
        required property int index
        readonly property int dist: Math.abs(index - (lyricsList.activeIndex >= 0 ? lyricsList.activeIndex : 0))
        readonly property bool isActive: dist === 0

        width: lyricsList.width
        height: 30

        Text {
            anchors.centerIn: parent
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: (modelData && modelData.text) ? modelData.text : ""
            font.family: Theme.fontFamily
            font.pixelSize: isActive ? 16 : (dist === 1 ? 13 : 12)
            font.bold: isActive
            font.weight: isActive ? Font.Bold : Font.Medium
            color: isActive ? Theme.primary : (Theme.isDarkPalette ? "#f5ffffff" : Theme.fg)
            style: Text.Outline
            styleColor: Theme.isDarkPalette ? "#f0000000" : "#ccffffff"
            opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.82 : (dist === 2 ? 0.45 : 0.0))
            scale: dist === 0 ? 1.04 : (dist === 1 ? 0.98 : 0.92)

            Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
            Behavior on color { ColorAnimation { duration: 220 } }
        }
    }
}

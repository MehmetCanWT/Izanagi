import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: slider
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    property color fillColor: Theme.accent
    signal moved(real value)

    readonly property real ratio: Math.max(0, Math.min(1, (value - minValue) / Math.max(1, maxValue - minValue)))

    Layout.fillWidth: true
    height: 20

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: 4
        color: Theme.surfaceContainerHigh

        Rectangle {
            width: parent.width * slider.ratio
            height: parent.height
            radius: 4
            color: slider.fillColor
        }
    }

    Rectangle {
        x: Math.max(0, Math.min(parent.width - width, parent.width * slider.ratio - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: "#ffffff"
    }

    MouseArea {
        anchors.fill: parent
        function emitAt(mx) {
            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
            slider.moved(slider.minValue + r * (slider.maxValue - slider.minValue))
        }
        onPressed: (mouse) => emitAt(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) emitAt(mouse.x) }
    }
}

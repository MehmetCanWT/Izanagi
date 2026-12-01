import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: slider
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    property color fillColor: Theme.accent
    property bool dragging: dragArea.pressed
    signal moved(real value)
    signal stepped(int delta)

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

            Behavior on width {
                enabled: !slider.dragging
                NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
            }
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    Rectangle {
        x: Math.max(0, Math.min(parent.width - width, parent.width * slider.ratio - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: "#ffffff"
        scale: (slider.dragging || dragArea.containsMouse) ? 1.15 : 1.0

        Behavior on x {
            enabled: !slider.dragging
            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true

        function emitAt(mx) {
            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
            slider.moved(slider.minValue + r * (slider.maxValue - slider.minValue))
        }
        onPressed: (mouse) => emitAt(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) emitAt(mouse.x) }
        onWheel: (wheel) => {
            const step = wheel.angleDelta.y > 0 ? 5 : -5
            slider.stepped(step)
            slider.moved(Math.max(slider.minValue, Math.min(slider.maxValue, slider.value + step)))
        }
    }
}

import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: slider
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    property color fillColor: Theme.accent
    property bool dragging: false
    property bool settling: false
    property real localValue: 0
    signal moved(real value)
    signal committed(real value)
    signal stepped(int delta)

    readonly property real displayValue: (dragging || settling) ? localValue : value
    readonly property real ratio: Math.max(0, Math.min(1, (displayValue - minValue) / Math.max(1, maxValue - minValue)))

    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitHeight: 26
    height: 26

    Timer {
        id: settleTimer
        interval: 320
        repeat: false
        onTriggered: slider.settling = false
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: 4
        color: Theme.sliderTrack

        Rectangle {
            width: parent.width * slider.ratio
            height: parent.height
            radius: 4
            color: slider.fillColor

            Behavior on color { ColorAnimation { duration: 100 } }
        }
    }

    Rectangle {
        id: thumb
        x: Math.max(0, Math.min(parent.width - width, parent.width * slider.ratio - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: Theme.sliderThumb
        border.width: 2
        border.color: slider.fillColor
        scale: (slider.dragging || dragArea.containsMouse) ? 1.14 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.topMargin: -5
        anchors.bottomMargin: -5
        hoverEnabled: true
        preventStealing: true
        propagateComposedEvents: false
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor

        function valueAt(mx) {
            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
            return slider.minValue + r * (slider.maxValue - slider.minValue)
        }

        onPressed: (mouse) => {
            mouse.accepted = true
            settleTimer.stop()
            slider.settling = false
            slider.dragging = true
            slider.localValue = valueAt(mouse.x)
            slider.moved(slider.localValue)
        }

        onPositionChanged: (mouse) => {
            if (!slider.dragging) return
            mouse.accepted = true
            slider.localValue = valueAt(mouse.x)
            slider.moved(slider.localValue)
        }

        onReleased: (mouse) => {
            if (!slider.dragging) return
            mouse.accepted = true
            slider.localValue = valueAt(mouse.x)
            slider.dragging = false
            slider.settling = true
            settleTimer.restart()
            slider.committed(slider.localValue)
        }

        onCanceled: {
            if (!slider.dragging) return
            slider.dragging = false
            slider.settling = true
            settleTimer.restart()
            slider.committed(slider.localValue)
        }

        onWheel: (wheel) => {
            const step = wheel.angleDelta.y > 0 ? 5 : -5
            const next = Math.max(slider.minValue, Math.min(slider.maxValue, slider.displayValue + step))
            slider.localValue = next
            slider.settling = true
            settleTimer.restart()
            slider.stepped(step)
            slider.moved(next)
            slider.committed(next)
            wheel.accepted = true
        }
    }
}

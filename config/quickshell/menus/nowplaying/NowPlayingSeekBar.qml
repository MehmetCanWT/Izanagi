import QtQuick
import QtQuick.Layouts
import "../.."
import "../../services/MprisUtils.js" as MprisUtils

ColumnLayout {
    id: seekRoot
    required property real posSec
    required property real lenSec
    required property bool canSeek
    signal seekCommitted(real targetSec)

    property bool dragging: false
    property bool settling: false
    property real localPos: 0

    readonly property real displayPos: (dragging || settling) ? localPos : posSec
    readonly property real progress: lenSec > 0 ? Math.max(0, Math.min(1, displayPos / lenSec)) : 0

    Layout.fillWidth: true
    spacing: 4

    Timer {
        id: settleTimer
        interval: 380
        repeat: false
        onTriggered: seekRoot.settling = false
    }

    Item {
        id: seekBar
        Layout.fillWidth: true
        Layout.preferredHeight: 18

        Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: (seekMa.containsMouse || seekRoot.dragging) ? 6 : 4
            radius: height / 2
            color: Theme.sliderTrack
            Behavior on height { NumberAnimation { duration: 90 } }

            Rectangle {
                width: Math.max(0, parent.width * seekRoot.progress)
                height: parent.height
                radius: parent.radius
                color: Theme.primary
            }
        }

        Rectangle {
            visible: seekRoot.lenSec > 0
            width: (seekMa.containsMouse || seekRoot.dragging) ? 14 : 10
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * seekRoot.progress - width / 2))
            color: Theme.primary
            border.width: 2
            border.color: Theme.fgOnPrimary
            Behavior on width { NumberAnimation { duration: 90 } }
        }

        MouseArea {
            id: seekMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: seekRoot.canSeek
            cursorShape: seekRoot.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

            function posFromMouse(mx) {
                const ratio = Math.max(0, Math.min(1, mx / Math.max(1, seekBar.width)))
                return ratio * seekRoot.lenSec
            }

            onPressed: (m) => {
                seekRoot.dragging = true
                seekRoot.settling = false
                settleTimer.stop()
                seekRoot.localPos = posFromMouse(m.x)
            }
            onPositionChanged: (m) => { if (pressed) seekRoot.localPos = posFromMouse(m.x) }
            onReleased: (m) => {
                const target = posFromMouse(m.x)
                seekRoot.localPos = target
                seekRoot.dragging = false
                seekRoot.settling = true
                seekRoot.seekCommitted(target)
                settleTimer.restart()
            }
            onCanceled: {
                seekRoot.dragging = false
                seekRoot.settling = false
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            text: MprisUtils.fmtTime(seekRoot.displayPos)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
        }

        Item { Layout.fillWidth: true }

        Text {
            text: seekRoot.lenSec > 0 ? MprisUtils.fmtTime(seekRoot.lenSec) : "--:--"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
        }
    }
}

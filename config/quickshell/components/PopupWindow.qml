import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: popup
    property bool open: false
    property int panelWidth: 356
    property int maxPanelHeight: 0
    property bool alignLeft: false
    property real anchorX: -1
    property int spacing: 10
    default property alias content: col.data
    signal closeRequested()

    readonly property real targetX: {
        const minX = 12
        const maxX = Math.max(minX, popup.width - panelWidth - 12)
        if (anchorX >= 0) return Math.max(minX, Math.min(maxX, Math.round(anchorX - panelWidth / 2)))
        return alignLeft ? minX : maxX
    }

    visible: open || card.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onClicked: popup.closeRequested() }

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 24
        spread: 1
        offset: Qt.vector2d(0, 6)
        color: Qt.rgba(0, 0, 0, (Theme.isDarkPalette ? 0.50 : 0.22) * card.opacity)
        transform: Translate { y: slideTr.y }
    }

    Rectangle {
        id: card
        x: popup.targetX
        y: Theme.barMarginTop + Theme.barHeight + 8
        width: popup.panelWidth
        height: popup.maxPanelHeight > 0
            ? Math.min(popup.maxPanelHeight, col.implicitHeight + 32)
            : (col.implicitHeight + 32)
        radius: 18
        color: Theme.ccPanelBg
        border.width: 1
        border.color: Theme.outlineVariant
        focus: popup.open
        opacity: popup.open ? 1.0 : 0.0
        transform: Translate {
            id: slideTr
            y: popup.open ? 0 : -10
            Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; onClicked: (mouse) => mouse.accepted = true }
        Keys.onEscapePressed: popup.closeRequested()

        ColumnLayout {
            id: col
            anchors {
                left: parent.left; right: parent.right; top: parent.top
                leftMargin: 16; rightMargin: 16; topMargin: 16; bottomMargin: 16
            }
            spacing: popup.spacing
        }
    }
}

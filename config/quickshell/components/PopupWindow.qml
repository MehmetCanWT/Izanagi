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
    property bool alignCenter: false
    property real anchorX: -1
    property int spacing: Theme.spaceMd
    property int pad: Theme.padLg
    default property alias content: col.data
    signal closeRequested()

    readonly property int resolvedWidth: Math.max(1, Math.min(panelWidth, popup.width - 24))
    readonly property int panelTop: Theme.barMarginTop + Theme.barHeight + 8
    readonly property int availableHeight: Math.max(1, popup.height - panelTop - 16)
    readonly property int contentHeight: col.implicitHeight + pad * 2
    readonly property int resolvedHeight: {
        const cap = maxPanelHeight > 0 ? Math.min(maxPanelHeight, availableHeight) : availableHeight
        return Math.max(1, Math.min(cap, contentHeight))
    }

    readonly property real targetX: {
        const minX = 12
        const maxX = Math.max(minX, popup.width - resolvedWidth - 12)
        if (anchorX >= 0) return Math.max(minX, Math.min(maxX, Math.round(anchorX - resolvedWidth / 2)))
        if (alignCenter) return Math.max(minX, Math.round((popup.width - resolvedWidth) / 2))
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
        y: popup.panelTop
        width: popup.resolvedWidth
        height: popup.resolvedHeight
        radius: Theme.radiusLg + 2
        color: Theme.ccPanelBg
        border.width: 1
        border.color: Theme.outlineVariant
        clip: true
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
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: popup.pad
                rightMargin: popup.pad
            }
            spacing: popup.spacing
        }
    }
}

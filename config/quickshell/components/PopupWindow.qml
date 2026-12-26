import QtQuick
import QtQuick.Layouts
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

    readonly property int fillet: 16
    readonly property int barBottom: Theme.barMarginTop + Theme.barHeight
    readonly property int barSafeLeft: Theme.barMarginSide + Theme.barRadius + 2
    readonly property int barSafeRight: popup.width - Theme.barMarginSide - Theme.barRadius - 2
    readonly property real targetX: {
        const minX = barSafeLeft + fillet
        const maxX = Math.max(minX, barSafeRight - panelWidth - fillet)
        if (anchorX >= 0) return Math.max(minX, Math.min(maxX, Math.round(anchorX - panelWidth / 2)))
        return alignLeft ? minX : maxX
    }

    visible: open || cardWrap.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        onClicked: popup.closeRequested()
    }

    Item {
        id: cardWrap
        x: popup.targetX - popup.fillet
        y: popup.barBottom - 1
        width: popup.panelWidth + popup.fillet * 2
        height: (popup.maxPanelHeight > 0
            ? Math.min(popup.maxPanelHeight, col.implicitHeight + 30)
            : (col.implicitHeight + 30)) + 1
        focus: popup.open
        opacity: popup.open ? 1.0 : 0.0
        transform: Translate {
            y: popup.open ? 0 : -8
            Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: popup.closeRequested()

        BarMergeShape {
            anchors.fill: parent
            leftFillet: popup.fillet
            rightFillet: popup.fillet
            bottomRadius: 18
            fillColor: Theme.barBackground
            borderColor: Theme.barBorder
        }

        // Content area aligned inside the menu body (between the two fillets)
        Item {
            x: popup.fillet
            y: 1
            width: popup.panelWidth
            height: parent.height - 1

            MouseArea {
                anchors.fill: parent
                onClicked: (mouse) => mouse.accepted = true
            }

            ColumnLayout {
                id: col
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 16
                    rightMargin: 16
                    topMargin: 14
                    bottomMargin: 16
                }
                spacing: popup.spacing
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: popup
    property bool open: false
    property int panelWidth: 340
    property int maxPanelHeight: 0
    property bool alignLeft: false
    property real anchorX: -1
    property int spacing: 10
    default property alias content: col.data
    signal closeRequested()

    visible: open || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        onClicked: popup.closeRequested()
    }

    Rectangle {
        id: card
        x: popup.anchorX >= 0
            ? Math.max(8, Math.min(Math.max(8, popup.width - width - 8), Math.round(popup.anchorX - width / 2)))
            : (popup.alignLeft ? 10 : Math.max(8, popup.width - width - 10))
        y: 42
        width: popup.panelWidth
        height: popup.maxPanelHeight > 0
            ? Math.min(popup.maxPanelHeight, col.implicitHeight + 24)
            : (col.implicitHeight + 24)
        radius: 14
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
        focus: popup.open
        opacity: popup.open ? 1.0 : 0.0
        scale: popup.open ? 1.0 : 0.96
        transformOrigin: popup.anchorX >= 0 ? Item.Top : (popup.alignLeft ? Item.TopLeft : Item.TopRight)

        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: (mouse) => mouse.accepted = true
        }

        Keys.onEscapePressed: popup.closeRequested()

        ColumnLayout {
            id: col
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 12
            }
            spacing: popup.spacing
        }
    }
}

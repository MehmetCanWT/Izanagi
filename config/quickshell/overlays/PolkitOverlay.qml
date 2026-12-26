import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import ".."

Scope {
    id: root

    PolkitAgent {
        id: agent
        path: "/org/izanagi/PolicyKit1/AuthenticationAgent"
        onAuthenticationRequestStarted: {
            pwInput.text = ""
            pwInput.forceActiveFocus()
        }
    }

    readonly property var flow: agent.flow
    readonly property bool active: agent.isActive && flow !== null

    function submit() {
        if (!root.flow) return
        root.flow.submit(pwInput.text)
        pwInput.text = ""
    }

    function cancel() {
        if (root.flow) root.flow.cancelAuthenticationRequest()
        pwInput.text = ""
    }

    PanelWindow {
        visible: root.active
        anchors { top: true; bottom: true; left: true; right: true }
        color: Qt.rgba(0, 0, 0, 0.45)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 28
            spread: 2
            offset: Qt.vector2d(0, 8)
            color: Qt.rgba(0, 0, 0, 0.50)
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 420)
            height: col.implicitHeight + 32
            radius: 16
            color: Theme.ccPanelBg
            border.width: 1
            border.color: (root.flow && root.flow.failed) ? Theme.error : Theme.primary

            ColumnLayout {
                id: col
                anchors { fill: parent; margins: 16 }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "󰌾"
                        font.family: Theme.fontFamily
                        font.pixelSize: 20
                        color: Theme.primary
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Authentication Required"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.fg
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.flow ? root.flow.message : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: Theme.fgDim
                    wrapMode: Text.Wrap
                }

                Text {
                    visible: root.flow && (root.flow.supplementaryMessage || "").length > 0
                    Layout.fillWidth: true
                    text: root.flow ? root.flow.supplementaryMessage : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: (root.flow && root.flow.supplementaryIsError) ? Theme.error : Theme.primary
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    visible: root.flow && root.flow.isResponseRequired
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: 10
                    color: Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: pwInput.activeFocus ? Theme.primary : Theme.outlineVariant

                    TextInput {
                        id: pwInput
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.fg
                        echoMode: (root.flow && root.flow.responseVisible) ? TextInput.Normal : TextInput.Password
                        clip: true
                        focus: root.active
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: root.cancel()

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: (root.flow && root.flow.inputPrompt) ? root.flow.inputPrompt : "Password..."
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.fgDim
                            visible: !pwInput.text
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        Layout.preferredWidth: 86; Layout.preferredHeight: 32; radius: 9
                        color: Theme.surfaceContainerHigh
                        border.width: 1; border.color: Theme.outlineVariant
                        Text { anchors.centerIn: parent; text: "Cancel"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cancel() }
                    }
                    Rectangle {
                        Layout.preferredWidth: 104; Layout.preferredHeight: 32; radius: 9
                        color: Theme.primary
                        Text { anchors.centerIn: parent; text: "Authorize"; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fgOnPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.submit() }
                    }
                }
            }
        }
    }
}

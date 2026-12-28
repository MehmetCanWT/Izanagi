import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import ".."
import "../components"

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
            width: Math.max(300, Math.min(parent.width - 40, 424))
            height: col.implicitHeight + Theme.padLg * 2
            radius: Theme.radiusLg
            color: Theme.ccPanelBg
            border.width: 1
            border.color: (root.flow && root.flow.failed) ? Theme.error : Theme.primary

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Theme.padLg; rightMargin: Theme.padLg }
                spacing: Theme.spaceMd + 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceMd
                    Text { text: "󰌾"; font.family: Theme.fontFamily; font.pixelSize: 20; color: Theme.primary; Layout.alignment: Qt.AlignVCenter }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; text: "Authentication Required"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.bold: true; color: Theme.fg; elide: Text.ElideRight }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.flow ? root.flow.message : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    color: Theme.fgDim
                    wrapMode: Text.Wrap
                }

                Text {
                    visible: root.flow && (root.flow.supplementaryMessage || "").length > 0
                    Layout.fillWidth: true
                    text: root.flow ? root.flow.supplementaryMessage : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: (root.flow && root.flow.supplementaryIsError) ? Theme.error : Theme.primary
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    visible: root.flow && root.flow.isResponseRequired
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: Theme.radiusSm + 2
                    color: Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: pwInput.activeFocus ? Theme.primary : Theme.outlineVariant

                    TextInput {
                        id: pwInput
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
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
                            font.pixelSize: Theme.fontMd
                            color: Theme.fgDim
                            visible: !pwInput.text
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm
                    Item { Layout.fillWidth: true }
                    PillButton { text: "Cancel"; minHeight: 34; hPad: 16; onClicked: root.cancel() }
                    PillButton { text: "Authorize"; active: true; minHeight: 34; hPad: 18; onClicked: root.submit() }
                }
            }
        }
    }
}

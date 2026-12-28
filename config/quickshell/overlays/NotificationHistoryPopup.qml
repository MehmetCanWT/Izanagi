import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PopupWindow {
    id: popup
    required property var history
    required property var groupedHistory
    required property bool dnd

    signal toggleDndRequested()
    signal clearRequested()

    panelWidth: 368
    maxPanelHeight: 480
    spacing: Theme.spaceMd

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceSm

        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            text: "󰂚  Notifications (" + popup.history.length + ")"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLg
            font.bold: true
            color: Theme.fg
            elide: Text.ElideRight
        }

        PillButton {
            text: popup.dnd ? "󰂛 DND On" : "󰂚 DND"
            active: popup.dnd
            minHeight: 26
            onClicked: popup.toggleDndRequested()
        }

        PillButton {
            visible: popup.history.length > 0
            text: "Clear"
            danger: true
            minHeight: 26
            onClicked: popup.clearRequested()
        }
    }

    Text {
        visible: popup.history.length === 0
        Layout.fillWidth: true
        Layout.topMargin: 22
        Layout.bottomMargin: 22
        horizontalAlignment: Text.AlignHCenter
        text: popup.dnd ? "Do Not Disturb is active" : "No notifications yet"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontMd
        color: Theme.fgDim
    }

    ListView {
        visible: popup.groupedHistory.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(370, contentHeight)
        clip: true
        spacing: Theme.spaceSm - 2
        model: popup.groupedHistory
        boundsBehavior: Flickable.StopAtBounds

        delegate: SurfaceCard {
            required property var modelData
            width: ListView.view.width
            padH: Theme.padMd
            padV: Theme.padSm
            contentSpacing: 3
            radius: Theme.radiusMd - 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceSm - 2

                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: modelData.summary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    elide: Text.ElideRight
                }

                Rectangle {
                    visible: modelData.count > 1
                    Layout.preferredWidth: cntTxt.implicitWidth + 10
                    Layout.preferredHeight: 16
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    color: Theme.primary
                    Text {
                        id: cntTxt
                        anchors.centerIn: parent
                        text: "×" + modelData.count
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.bold: true
                        color: Theme.fgOnPrimary
                    }
                }

                Text {
                    text: modelData.appName + " · " + modelData.time
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.primary
                }
            }

            Text {
                visible: modelData.body.length > 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: modelData.body
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }
    }
}

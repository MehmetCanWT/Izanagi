import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    readonly property int notifCount: root.cc.notifHistory ? root.cc.notifHistory.length : 0

    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceMd

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusSm + 2
                color: root.cc.dndOn ? Theme.primaryContainer : Theme.surfaceContainerHighest

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.cc.dndOn ? "󰂛" : "󰂜"
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    color: root.cc.dndOn ? Theme.primary : Theme.fgDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: root.cc.dndOn ? "Do Not Disturb" : "Notifications"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                Text {
                    text: root.cc.dndOn ? "Alerts silenced" : (root.notifCount + " in history")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.fgDim
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
            }

            PillButton {
                text: "Clear"
                minHeight: 28
                onClicked: { if (root.cc.notifRef) root.cc.notifRef.history = [] }
            }

            TogglePill {
                active: root.cc.dndOn
                activeText: "DND"
                inactiveText: "ON"
                onToggled: {
                    if (root.cc.notifRef) root.cc.notifRef.dnd = !root.cc.notifRef.dnd
                    else root.cc.dndOn = !root.cc.dndOn
                }
            }
        }
    }

    SurfaceCard {
        visible: root.notifCount === 0
        padH: Theme.padLg
        padV: Theme.padLg + 6
        contentSpacing: Theme.spaceSm

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.cc.dndOn ? "󰂛" : "󰂜"
            font.family: Theme.iconFont
            font.pixelSize: 34
            color: Theme.fgDim
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "No notifications"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.bold: true
            color: Theme.fg
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.cc.dndOn ? "Do Not Disturb is active" : "You're all caught up"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
            wrapMode: Text.WordWrap
        }
    }

    readonly property var groupedHistory: (root.cc.notifRef && root.cc.notifRef.groupedHistory) ? root.cc.notifRef.groupedHistory : (root.cc.notifHistory || [])

    Repeater {
        model: root.groupedHistory
        delegate: SurfaceCard {
            required property var modelData
            padH: Theme.padMd
            padV: Theme.padSm
            contentSpacing: 3
            radius: Theme.radiusMd - 1

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceSm
                Text {
                    text: modelData.summary || ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                }
                Rectangle {
                    visible: (modelData.count || 0) > 1
                    Layout.preferredWidth: badgeTxt.implicitWidth + 10
                    Layout.preferredHeight: 16
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    color: Theme.primary
                    Text {
                        id: badgeTxt
                        anchors.centerIn: parent
                        text: "×" + (modelData.count || 1)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.bold: true
                        color: Theme.fgOnPrimary
                    }
                }
                Text {
                    visible: !!(modelData.appName || modelData.time)
                    text: (modelData.appName ? (modelData.appName + (modelData.time ? " · " : "")) : "") + (modelData.time || "")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.primary
                }
            }

            Text {
                visible: (modelData.body || "").length > 0
                text: modelData.body || ""
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }
        }
    }
}

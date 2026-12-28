import QtQuick
import QtQuick.Layouts
import "../.."

Rectangle {
    id: rail
    required property var tabs
    required property string activeTab
    signal tabSelected(string tabId)

    Layout.preferredWidth: 46
    Layout.fillHeight: true
    radius: Theme.radiusMd + 2
    color: Theme.ccRailBg
    border.width: 1
    border.color: Theme.ccCardBorder

    ColumnLayout {
        anchors {
            fill: parent
            margins: 5
        }
        spacing: 4

        Repeater {
            model: rail.tabs
            delegate: Rectangle {
                required property var modelData
                readonly property bool sel: rail.activeTab === modelData.id
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 24
                Layout.maximumHeight: 36
                radius: Theme.radiusSm + 2
                color: sel ? Theme.primary : (rm.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                border.width: sel ? 1 : 0
                border.color: Theme.ccActiveBorder

                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.icon
                    font.family: Theme.iconFont
                    font.pixelSize: Math.min(16, Math.max(12, Math.round(parent.height * 0.52)))
                    color: sel ? Theme.fgOnPrimary : Theme.fg
                }

                MouseArea {
                    id: rm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rail.tabSelected(modelData.id)
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + Theme.barMarginTop + 2
    color: "transparent"

    property bool dndOn: false
    property int notifCount: 0
    property bool wakeLockOn: false
    property var controlCenter: null
    property var localSendMenu: null
    property var nowPlayingMenu: null

    BarStatsService { id: barStats }

    function tabForTarget(target) {
        const map = {
            calendar: "calendar",
            audio: "audio",
            brightness: "display",
            wifi: "network",
            network: "network",
            bluetooth: "bluetooth",
            battery: "power",
            notifications: "notifications",
            power: "power",
            system: "system",
            game: "game"
        }
        return map[target] || "home"
    }

    function togglePopup(target) {
        if (bar.controlCenter) bar.controlCenter.toggleMenu(bar.tabForTarget(target))
    }

    function scheduleFastRefresh() { barStats.scheduleFastRefresh() }

    Item {
        id: barRoot
        anchors {
            fill: parent
            topMargin: Theme.barMarginTop + 2
            leftMargin: Theme.barMarginSide + 2
            rightMargin: Theme.barMarginSide + 2
        }

        // Dynamic free space budget for centered island so it never collides with side pill groups
        readonly property int sideFootprint: Math.max(leftGroup.implicitWidth, rightGroup.implicitWidth)
        readonly property int centerBudget: Math.max(120, barRoot.width - sideFootprint * 2 - wsRow.implicitWidth - 36)

        Row {
            anchors.centerIn: parent
            spacing: Theme.spaceSm
            z: 2

            BarWorkspaces { id: wsRow; anchors.verticalCenter: parent.verticalCenter }

            BarIsland {
                id: barIsland
                anchors.verticalCenter: parent.verticalCenter
                maxMediaWidth: Math.max(120, Math.min(400, Math.min(Math.round(bar.width * 0.24), barRoot.centerBudget)))
                mediaOpen: !!(bar.nowPlayingMenu && bar.nowPlayingMenu.open)
                onOpenSystem: bar.togglePopup("game")
                onToggleMedia: {
                    if (bar.nowPlayingMenu) {
                        const pos = barIsland.mapToItem(bar.contentItem, barIsland.width / 2, 0).x
                        bar.nowPlayingMenu.toggleMenu(pos)
                    }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: Theme.spaceSm

            BarLeftGroup {
                id: leftGroup
                stats: barStats
                controlCenter: bar.controlCenter
                localSendMenu: bar.localSendMenu
                barContentItem: bar.contentItem
                onTogglePopup: (target) => bar.togglePopup(target)
            }

            Item { Layout.fillWidth: true }

            BarRightGroup {
                id: rightGroup
                anchorWindow: bar
                stats: barStats
                controlCenter: bar.controlCenter
                dndOn: bar.dndOn
                notifCount: bar.notifCount
                wakeLockOn: bar.wakeLockOn
                onTogglePopup: (target) => bar.togglePopup(target)
            }
        }
    }
}

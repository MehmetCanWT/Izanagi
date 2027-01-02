import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import ".."

Scope {
    id: root
    property bool dnd: false
    property bool historyOpen: false
    property real anchorX: -1
    property var history: []
    property bool gameMode: false
    property int heldCount: 0
    property string gameSummaryText: ""

    readonly property var groupedHistory: {
        const order = []
        const map = ({})
        for (let i = 0; i < history.length; i++) {
            const h = history[i]
            const key = h.appName || "Notification"
            if (!map[key]) {
                map[key] = { appName: key, summary: h.summary, body: h.body, time: h.time, count: 1 }
                order.push(key)
            } else {
                map[key].count++
            }
        }
        return order.map(k => map[k])
    }

    FileView {
        path: Theme.runtimeDir + "/izanagi-gamemode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const nowOn = text().trim() === "1"
            if (root.gameMode && !nowOn && root.heldCount > 0) {
                root.gameSummaryText = root.heldCount + (root.heldCount === 1 ? " notification" : " notifications") + " received while gaming"
                root.heldCount = 0
                summaryTimer.restart()
            }
            root.gameMode = nowOn
        }
    }

    Timer { id: summaryTimer; interval: 4500; repeat: false; onTriggered: root.gameSummaryText = "" }
    onHistoryOpenChanged: { if (!historyOpen) Qt.callLater(gc) }

    function toggleMenu(): void { root.historyOpen = !root.historyOpen }
    function closeMenu(): bool {
        if (!root.historyOpen) return false
        root.historyOpen = false
        return true
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleMenu() }
        function closeIfOpen(): bool { return root.closeMenu() }
        function toggleDnd(): void { root.dnd = !root.dnd }
        function clear(): void { root.history = [] }
    }

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        onNotification: (n) => {
            const item = {
                appName: n.appName || "Notification",
                summary: n.summary || n.appName || "Notification",
                body: n.body || "",
                time: Qt.formatDateTime(new Date(), "HH:mm")
            }
            const next = [item].concat(root.history)
            if (next.length > 30) next.length = 30
            root.history = next

            if (root.dnd) return
            if (root.gameMode && n.urgency !== NotificationUrgency.Critical) {
                root.heldCount++
                return
            }
            n.tracked = true
        }
    }

    // Compact summary toast when leaving Game Mode with held notifications
    PanelWindow {
        visible: root.gameSummaryText.length > 0 && !root.dnd
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + Theme.barMarginTop + 8; right: 12 }
        implicitWidth: 320
        implicitHeight: 52
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMd + 2
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.primary

            RowLayout {
                anchors { fill: parent; leftMargin: Theme.padMd + 2; rightMargin: Theme.padMd }
                spacing: Theme.spaceSm
                Text { text: "󰂜"; font.family: Theme.fontFamily; font.pixelSize: 15; color: Theme.primary }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.gameSummaryText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.bold: true
                    color: Theme.fg
                    elide: Text.ElideRight
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.gameSummaryText = "" }
        }
    }

    // Live popup toasts
    PanelWindow {
        visible: !root.dnd && server.trackedNotifications.values.length > 0
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + Theme.barMarginTop + 8; right: 12 }
        implicitWidth: 368
        implicitHeight: col.implicitHeight + 20
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        ColumnLayout {
            id: col
            anchors { top: parent.top; right: parent.right; left: parent.left; rightMargin: 6; topMargin: 4 }
            spacing: Theme.spaceMd

            Repeater {
                model: server.trackedNotifications
                delegate: NotificationToast {
                    required property var modelData
                    notification: modelData
                }
            }
        }
    }

    NotificationHistoryPopup {
        open: root.historyOpen
        anchorX: root.anchorX
        history: root.history
        groupedHistory: root.groupedHistory
        dnd: root.dnd
        onCloseRequested: root.historyOpen = false
        onToggleDndRequested: root.dnd = !root.dnd
        onClearRequested: root.history = []
    }
}

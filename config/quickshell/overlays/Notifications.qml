import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick.Effects
import ".."
import "../components"

Scope {
    id: root
    property bool dnd: false
    property bool historyOpen: false
    property real anchorX: -1
    property var history: []
    property bool gameMode: false
    property int heldCount: 0
    property string gameSummaryText: ""

    // Grouped view of notification history by appName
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
        path: "/tmp/izanagi-gamemode"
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

    Timer {
        id: summaryTimer
        interval: 4500
        repeat: false
        onTriggered: root.gameSummaryText = ""
    }

    onHistoryOpenChanged: {
        if (!historyOpen) Qt.callLater(gc)
    }

    function toggleMenu(): void { root.historyOpen = !root.historyOpen }

    function closeMenu(): bool {
        if (root.historyOpen) {
            root.historyOpen = false
            return true
        }
        return false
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
        margins { top: Theme.barHeight + Theme.barMarginTop + 8; right: 10 }
        implicitWidth: 320
        implicitHeight: 52
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.primary
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                spacing: 8
                Text { text: "󰂜"; font.family: Theme.fontFamily; font.pixelSize: 15; color: Theme.primary }
                Text {
                    Layout.fillWidth: true
                    text: root.gameSummaryText
                    font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fg
                    elide: Text.ElideRight
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.gameSummaryText = "" }
        }
    }

    // Live popup toasts (matched to Control Center glass aesthetic)
    PanelWindow {
        visible: !root.dnd && server.trackedNotifications.values.length > 0
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + Theme.barMarginTop + 8; right: 10 }
        implicitWidth: 368
        implicitHeight: col.implicitHeight + 24
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        ColumnLayout {
            id: col
            anchors { top: parent.top; right: parent.right; left: parent.left; rightMargin: 6; topMargin: 4 }
            spacing: 10

            Repeater {
                model: server.trackedNotifications
                delegate: Item {
                    id: toastWrap
                    required property var modelData
                    readonly property bool hasImg: (modelData.image || "").length > 0
                    Layout.fillWidth: true
                    implicitHeight: toastBody.implicitHeight + 24
                    opacity: 1
                    transform: Translate { id: toastSlide; y: 0 }

                    Component.onCompleted: {
                        toastAnim.start()
                    }
                    ParallelAnimation {
                        id: toastAnim
                        NumberAnimation { target: toastWrap; property: "opacity"; from: 0; to: 1; duration: 150; easing.type: Easing.OutCubic }
                        NumberAnimation { target: toastSlide; property: "y"; from: -10; to: 0; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] }
                    }

                    RectangularShadow {
                        anchors.fill: toastCard
                        radius: toastCard.radius
                        blur: 18
                        spread: 1
                        offset: Qt.vector2d(0, 5)
                        color: "#77000000"
                    }

                    Rectangle {
                        id: toastCard
                        anchors.fill: parent
                        radius: 14
                        color: Theme.ccPanelBg
                        border.width: 1
                        border.color: modelData.urgency === NotificationUrgency.Critical ? Theme.error : Theme.ccCardBorder

                        // Subtle left accent bar
                        Rectangle {
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; leftMargin: 0; topMargin: 10; bottomMargin: 10 }
                            width: 3
                            radius: 2
                            color: modelData.urgency === NotificationUrgency.Critical ? Theme.error : Theme.primary
                        }

                        Timer {
                            interval: modelData.expireTimeout > 0 ? modelData.expireTimeout : 4500
                            running: true
                            onTriggered: modelData.dismiss()
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.dismiss()
                        }

                        RowLayout {
                            id: toastBody
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 12 }
                            spacing: 12

                            ClippingRectangle {
                                visible: toastWrap.hasImg
                                Layout.preferredWidth: 48
                                Layout.preferredHeight: 48
                                radius: 10
                                color: Theme.surfaceContainerHigh
                                contentUnderBorder: true
                                border.width: 1
                                border.color: Theme.ccCardBorder

                                Image {
                                    anchors.fill: parent
                                    source: toastWrap.hasImg ? modelData.image : ""
                                    sourceSize: Qt.size(96, 96)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.summary || modelData.appName || "Notification"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: Theme.fg
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        visible: (modelData.appName || "").length > 0
                                        text: modelData.appName || ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.primary
                                    }
                                    Text {
                                        text: "󰅖"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.fgDim
                                    }
                                }

                                Text {
                                    visible: (modelData.body || "").length > 0
                                    Layout.fillWidth: true
                                    text: modelData.body || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.fgDim
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Notification History & DND Center
    PopupWindow {
        open: root.historyOpen
        anchorX: root.anchorX
        panelWidth: 360
        maxPanelHeight: 480
        spacing: 10
        onCloseRequested: root.historyOpen = false

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "󰂚  Notifications (" + root.history.length + ")"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.bold: true
                color: Theme.fg
            }

            Rectangle {
                Layout.preferredWidth: dndBtnText.implicitWidth + 14
                height: 24
                radius: 6
                color: root.dnd ? Theme.accent : Theme.surfaceContainer

                Text {
                    id: dndBtnText
                    anchors.centerIn: parent
                    text: root.dnd ? "󰂛 DND On" : "󰂚 DND"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: root.dnd
                    color: root.dnd ? Theme.fgOnPrimary : Theme.fg
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.dnd = !root.dnd
                }
            }

            Rectangle {
                visible: root.history.length > 0
                Layout.preferredWidth: clrBtnText.implicitWidth + 14
                height: 24
                radius: 6
                color: Theme.surfaceContainer

                Text {
                    id: clrBtnText
                    anchors.centerIn: parent
                    text: "Clear"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.error
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.history = []
                }
            }
        }

        Text {
            visible: root.history.length === 0
            Layout.fillWidth: true
            Layout.topMargin: 18
            Layout.bottomMargin: 18
            horizontalAlignment: Text.AlignHCenter
            text: root.dnd ? "Do Not Disturb is active" : "No notifications yet"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: Theme.textDim
        }

        ListView {
            visible: root.groupedHistory.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(390, contentHeight)
            clip: true
            spacing: 6
            model: root.groupedHistory

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: itemCol.implicitHeight + 16
                radius: 10
                color: Theme.surfaceContainer

                ColumnLayout {
                    id: itemCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: modelData.summary
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.fg
                            elide: Text.ElideRight
                        }
                        Rectangle {
                            visible: modelData.count > 1
                            Layout.preferredWidth: cntTxt.implicitWidth + 10
                            Layout.preferredHeight: 16
                            radius: 8
                            color: Theme.primary
                            Text {
                                id: cntTxt
                                anchors.centerIn: parent
                                text: "×" + modelData.count
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.fgOnPrimary
                            }
                        }
                        Text {
                            text: modelData.appName + " · " + modelData.time
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            color: Theme.accent
                        }
                    }

                    Text {
                        visible: modelData.body.length > 0
                        Layout.fillWidth: true
                        text: modelData.body
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textDim
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}

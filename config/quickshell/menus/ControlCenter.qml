import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../components"
import "cc"

Scope {
    id: root
    property int topOffset: Theme.barHeight + Theme.barMarginTop + 8

    property alias open: ccState.open
    property alias activeTab: ccState.activeTab
    property alias dndOn: ccState.dndOn
    property alias notifHistory: ccState.notifHistory
    property alias notifRef: ccState.notifRef
    property alias caffeineOn: ccState.caffeineOn
    property alias nightLightOn: ccState.nightLightOn
    property alias nightTemp: ccState.nightTemp

    signal changed()

    readonly property var tabs: [
        { id: "home", title: "Home", icon: "󰋜", file: "HomeTab.qml" },
        { id: "audio", title: "Audio", icon: "󰕾", file: "AudioTab.qml" },
        { id: "network", title: "WiFi", icon: "󰤨", file: "NetworkTab.qml" },
        { id: "bluetooth", title: "Bluetooth", icon: "󰂯", file: "BluetoothTab.qml" },
        { id: "display", title: "Display", icon: "󰍹", file: "DisplayTab.qml" },
        { id: "game", title: "Game Center", icon: "󰊴", file: "GameTab.qml" },
        { id: "palette", title: "Palette", icon: "󰏘", file: "PaletteTab.qml" },
        { id: "system", title: "System", icon: "󰘚", file: "SystemTab.qml" },
        { id: "notifications", title: "Notifications", icon: "󰂜", file: "NotificationsTab.qml" },
        { id: "power", title: "Power", icon: "󰓅", file: "PowerTab.qml" },
        { id: "calendar", title: "Calendar", icon: "󰃭", file: "CalendarTab.qml" }
    ]
    readonly property var activeMeta: tabs.find(t => t.id === activeTab) || tabs[0]
    readonly property string activeTitle: activeMeta.title

    ControlCenterState {
        id: ccState
        onChanged: root.changed()
        onOpenChanged: {
            if (open) {
                root.loadActiveTab()
                ccState.scheduleOpenRefresh()
            }
        }
        onActiveTabChanged: {
            if (ccState.open) {
                tabViewport.contentY = 0
                root.loadActiveTab()
            }
        }
    }

    function loadActiveTab() {
        if (!win.visible && !ccState.open) {
            tabLoader.setSource("")
            return
        }
        const meta = tabs.find(t => t.id === ccState.activeTab) || tabs[0]
        tabLoader.setSource("cc/" + meta.file, { cc: ccState })
    }

    function openTab(tab): void {
        if (tab) ccState.activeTab = tab
        ccState.open = true
        ccState.scheduleOpenRefresh()
    }

    function toggleMenu(tab): void {
        const target = tab || "home"
        if (ccState.open && ccState.activeTab === target) ccState.open = false
        else root.openTab(target)
    }

    function closeMenu(): bool {
        if (!ccState.open) return false
        ccState.open = false
        return true
    }

    function setNightLight(on, temp) { ccState.setNightLight(on, temp) }
    function toggleWifi() { ccState.toggleWifi() }
    function toggleBt() { ccState.toggleBt() }
    function toggleCaffeine() { ccState.toggleCaffeine() }

    IpcHandler {
        target: "controlcenter"
        function toggle(tab: string): void { root.toggleMenu(tab) }
        function openTab(tab: string): void { root.openTab(tab) }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    PanelWindow {
        id: win
        visible: ccState.open || card.opacity > 0.01
        onVisibleChanged: if (!visible) tabLoader.setSource("")
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: ccState.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: ccState.open = false }

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            blur: 20
            spread: 1
            offset: Qt.vector2d(0, 6)
            color: Qt.rgba(Theme.shadowColor.r, Theme.shadowColor.g, Theme.shadowColor.b, Theme.shadowColor.a * card.opacity)
            transform: Translate { y: cardSlide.y }
        }

        Rectangle {
            id: card
            readonly property bool expandTab: ccState.activeTab === "home" || ccState.activeTab === "calendar"

            anchors.horizontalCenter: parent.horizontalCenter
            y: root.topOffset
            width: Math.max(320, Math.min(580, parent.width - 24))
            height: Math.max(280, Math.min(476, parent.height - y - 16))
            radius: Theme.radiusLg + 2
            color: Theme.ccPanelBg
            border.width: 1
            border.color: Theme.outlineVariant
            clip: true
            focus: ccState.open
            opacity: ccState.open ? 1.0 : 0.0

            transform: Translate {
                id: cardSlide
                y: ccState.open ? 0 : -10
                Behavior on y { NumberAnimation { duration: ccState.open ? 160 : 110; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: ccState.open ? 140 : 100; easing.type: Easing.OutCubic } }

            Keys.onEscapePressed: ccState.open = false
            MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true }

            RowLayout {
                anchors { fill: parent; margins: Theme.padMd }
                spacing: Theme.spaceMd

                ControlCenterRail {
                    tabs: root.tabs
                    activeTab: ccState.activeTab
                    onTabSelected: (id) => {
                        ccState.activeTab = id
                        if (id === "network") ccState.scanWifi()
                        else if (id === "bluetooth") ccState.scanBt()
                        else if (id === "audio") ccState.scanAudio()
                        else if (id === "system") ccState.refreshSystem()
                        else if (id === "home") ccState.refreshMedia()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    spacing: Theme.spaceMd

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        spacing: Theme.spaceSm

                        Text {
                            text: root.activeTitle
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontLg
                            font.weight: Font.DemiBold
                            color: Theme.primary
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: [{ icon: "󰐥", act: "power" }, { icon: "󰅖", act: "close" }]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                Layout.alignment: Qt.AlignVCenter
                                radius: Theme.radiusSm + 1
                                color: hm.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg
                                border.width: 1
                                border.color: Theme.ccCardBorder
                                Behavior on color { ColorAnimation { duration: 100 } }

                                Text {
                                    anchors.fill: parent
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: modelData.icon
                                    font.family: Theme.iconFont
                                    font.pixelSize: 14
                                    color: Theme.fg
                                }

                                MouseArea {
                                    id: hm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData.act === "close" ? (ccState.open = false) : (ccState.activeTab = "power")
                                }
                            }
                        }
                    }

                    Flickable {
                        id: tabViewport
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        interactive: !ccState.sliderDragging
                        contentWidth: width
                        contentHeight: card.expandTab ? Math.max(height, tabLoader.implicitHeight) : tabLoader.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            id: tabScroll
                            policy: ScrollBar.AsNeeded
                            width: 4
                        }

                        Loader {
                            id: tabLoader
                            width: Math.max(1, tabViewport.width - (tabScroll.visible ? 8 : 0))
                            height: card.expandTab ? Math.max(tabViewport.height, implicitHeight) : implicitHeight
                        }
                    }
                }
            }
        }
    }
}

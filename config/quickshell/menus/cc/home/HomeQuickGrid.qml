import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../components"

GridLayout {
    id: quickGrid
    required property var cc

    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.fillHeight: true
    columns: 2
    rowSpacing: Theme.spaceSm
    columnSpacing: Theme.spaceSm

    Repeater {
        model: [
            { icon: !quickGrid.cc.wifiRadio ? "󰤭" : (quickGrid.cc.wifiConnected ? "󰤨" : "󰤩"), label: !quickGrid.cc.wifiRadio ? "WiFi Off" : (quickGrid.cc.wifiSsid || "WiFi"), active: quickGrid.cc.wifiRadio && quickGrid.cc.wifiConnected, id: "wifi" },
            { icon: "󰅶", label: "Caffeine", active: quickGrid.cc.caffeineOn, id: "caffeine" },
            { icon: quickGrid.cc.btPowered ? "󰂯" : "󰂲", label: "Bluetooth", active: quickGrid.cc.btPowered, id: "bt" },
            { icon: "󰖔", label: "Night Light", active: quickGrid.cc.nightLightOn, id: "nl" },
            { icon: quickGrid.cc.dndOn ? "󰂛" : "󰂜", label: "DND", active: quickGrid.cc.dndOn, id: "dnd" },
            { icon: quickGrid.cc.powerProfile === "performance" ? "󰓅" : (quickGrid.cc.powerProfile === "power-saver" ? "󰌪" : "󰾅"), label: quickGrid.cc.powerProfile === "performance" ? "Performance" : (quickGrid.cc.powerProfile === "power-saver" ? "Saver" : "Balanced"), active: quickGrid.cc.powerProfile === "performance", id: "pp" }
        ]
        delegate: ActionTile {
            required property var modelData
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            icon: modelData.icon
            label: modelData.label
            active: modelData.active
            usePrimaryGradient: true
            padH: Theme.padXs + 2
            padV: Theme.padSm
            onClicked: (m) => {
                const id = modelData.id
                if (m.button === Qt.RightButton) {
                    if (id === "wifi") { quickGrid.cc.activeTab = "network"; quickGrid.cc.scanWifi() }
                    else if (id === "bt") { quickGrid.cc.activeTab = "bluetooth"; quickGrid.cc.scanBt() }
                    else if (id === "nl") quickGrid.cc.activeTab = "display"
                    else if (id === "dnd") quickGrid.cc.activeTab = "notifications"
                    else if (id === "pp") quickGrid.cc.activeTab = "power"
                    return
                }
                if (id === "wifi") quickGrid.cc.toggleWifi()
                else if (id === "caffeine") quickGrid.cc.toggleCaffeine()
                else if (id === "bt") quickGrid.cc.toggleBt()
                else if (id === "nl") quickGrid.cc.setNightLight(!quickGrid.cc.nightLightOn, quickGrid.cc.nightTemp)
                else if (id === "dnd") { if (quickGrid.cc.notifRef) quickGrid.cc.notifRef.dnd = !quickGrid.cc.notifRef.dnd; else quickGrid.cc.dndOn = !quickGrid.cc.dndOn }
                else if (id === "pp") quickGrid.cc.cycleProfile()
            }
        }
    }
}

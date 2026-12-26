import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

ColumnLayout {
    id: tab
    required property var cc
    spacing: 12

    property var swatches: []
    property int seedIdx: 0
    property string scheme: "scheme-smart"
    property real contrast: 0.0
    property string mode: "dark"

    readonly property var schemes: [
        { id: "scheme-smart", label: "Smart" },
        { id: "scheme-tonal-spot", label: "Tonal" },
        { id: "scheme-fidelity", label: "Fidelity" },
        { id: "scheme-content", label: "Content" },
        { id: "scheme-monochrome", label: "Mono" }
    ]

    function applyPalette() {
        applyProc.command = [
            Quickshell.env("HOME") + "/.local/bin/apply-wallpaper",
            "--retheme",
            "--seed", String(tab.seedIdx),
            "--scheme", tab.scheme,
            "--contrast", tab.contrast.toFixed(2),
            "--mode", tab.mode
        ]
        applyProc.running = true
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/izanagi/palette.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d.seed !== undefined) tab.seedIdx = d.seed
                if (d.scheme) tab.scheme = d.scheme
                if (d.contrast !== undefined) tab.contrast = d.contrast
                if (d.mode) tab.mode = d.mode
            } catch (e) {}
        }
    }

    Process {
        id: swatchProc
        command: [Quickshell.env("HOME") + "/.local/bin/wp-colors"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim())
                    if (Array.isArray(arr)) tab.swatches = arr
                } catch (e) {}
            }
        }
    }

    Process { id: applyProc }

    Timer {
        id: applyDebounce
        interval: 220
        repeat: false
        onTriggered: tab.applyPalette()
    }

    // Seed swatches extracted from active wallpaper via matugen
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 84
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Seed Color"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: Theme.fgDim
                    Layout.fillWidth: true
                }
                Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 22
                    radius: 7
                    color: Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: Theme.outlineVariant
                    Text { anchors.centerIn: parent; text: "󰈊"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.primary }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/pick-color"])
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: tab.swatches
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool sel: tab.seedIdx === index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: 10
                        color: modelData
                        border.width: sel ? 2 : 1
                        border.color: sel ? "#ffffff" : Qt.rgba(1, 1, 1, 0.22)
                        Text {
                            visible: sel
                            anchors.centerIn: parent
                            text: "󰄬"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: (Qt.color(modelData).hslLightness > 0.58) ? "#11111b" : "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { tab.seedIdx = index; tab.applyPalette() }
                        }
                    }
                }
            }
        }
    }

    // Scheme selector
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 72
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 8
            Text {
                text: "Scheme"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.fgDim
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: tab.schemes
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool sel: tab.scheme === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 8
                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: sel ? Font.DemiBold : Font.Normal
                            color: sel ? Theme.fgOnPrimary : Theme.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { tab.scheme = modelData.id; tab.applyPalette() }
                        }
                    }
                }
            }
        }
    }

    // Contrast & Mode
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 112
        radius: 14
        color: Theme.ccCardBg
        border.width: 1
        border.color: Theme.ccCardBorder

        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Contrast"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fgDim; Layout.fillWidth: true }
                Text { text: tab.contrast.toFixed(2); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.primary }
            }

            SliderBar {
                Layout.fillWidth: true
                minValue: -40
                maxValue: 80
                value: Math.round(tab.contrast * 100)
                onMoved: (v) => {
                    tab.contrast = Math.round(v / 5) * 0.05
                    applyDebounce.restart()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [{ id: "dark", label: "Dark" }, { id: "smart", label: "Smart" }, { id: "light", label: "Light" }]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool sel: tab.mode === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 8
                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: sel ? Font.DemiBold : Font.Normal
                            color: sel ? Theme.fgOnPrimary : Theme.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { tab.mode = modelData.id; tab.applyPalette() }
                        }
                    }
                }
            }
        }
    }

    // Live token preview strip
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [
                { label: "Primary", col: Theme.primary },
                { label: "Secondary", col: Theme.secondary },
                { label: "Tertiary", col: Theme.tertiary },
                { label: "Surface", col: Theme.surfaceContainerHigh }
            ]
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: 10
                color: Theme.ccCardBg
                border.width: 1
                border.color: Theme.ccCardBorder
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 6
                    Rectangle { Layout.preferredWidth: 12; Layout.preferredHeight: 12; radius: 6; color: modelData.col; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25) }
                    Text { text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}

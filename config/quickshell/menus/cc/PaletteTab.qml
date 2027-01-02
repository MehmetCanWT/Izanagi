import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

ColumnLayout {
    id: tab
    required property var cc
    spacing: Theme.spaceMd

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
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/apply-wallpaper",
            "--retheme",
            "--seed", String(tab.seedIdx),
            "--scheme", tab.scheme,
            "--contrast", tab.contrast.toFixed(2),
            "--mode", tab.mode
        ])
    }

    FileView {
        path: Theme.stateDir + "/palette.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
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

    Timer {
        id: applyDebounce
        interval: 220
        repeat: false
        onTriggered: tab.applyPalette()
    }

    // Seed swatches
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            Text {
                text: "Seed Color"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
                color: Theme.fgDim
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }
            PillButton {
                icon: "󰈊"
                hPad: 8
                minHeight: 26
                onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/pick-color"])
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            Repeater {
                model: tab.swatches
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool sel: tab.seedIdx === index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: Theme.radiusSm + 2
                    color: modelData
                    border.width: sel ? 2 : 1
                    border.color: sel ? Theme.swatchSelectedBorder : Theme.subtleBorder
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

    // Scheme selector
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        Text {
            text: "Scheme"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
            color: Theme.fgDim
        }

        GridLayout {
            Layout.fillWidth: true
            columns: width < 340 ? 3 : 5
            rowSpacing: Theme.spaceSm - 2
            columnSpacing: Theme.spaceSm - 2
            Repeater {
                model: tab.schemes
                delegate: PillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: modelData.label
                    active: tab.scheme === modelData.id
                    hPad: 6
                    onClicked: { tab.scheme = modelData.id; tab.applyPalette() }
                }
            }
        }
    }

    // Contrast & Mode
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd
        contentSpacing: Theme.spaceMd

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Contrast"; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; color: Theme.fgDim; Layout.fillWidth: true }
            Text { text: tab.contrast.toFixed(2); font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.bold: true; color: Theme.primary }
        }

        SliderBar {
            minValue: -40
            maxValue: 80
            value: Math.round(tab.contrast * 100)
            onDraggingChanged: tab.cc.sliderDragging = dragging
            onMoved: (v) => {
                tab.contrast = Math.round(v / 5) * 0.05
                applyDebounce.restart()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm - 2
            Repeater {
                model: [{ id: "dark", label: "Dark" }, { id: "smart", label: "Smart" }, { id: "light", label: "Light" }]
                delegate: PillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: modelData.label
                    active: tab.mode === modelData.id
                    onClicked: { tab.mode = modelData.id; tab.applyPalette() }
                }
            }
        }
    }

    // Live token preview strip
    GridLayout {
        Layout.fillWidth: true
        columns: width < 340 ? 2 : 4
        rowSpacing: Theme.spaceSm
        columnSpacing: Theme.spaceSm

        Repeater {
            model: [
                { label: "Primary", col: Theme.primary },
                { label: "Secondary", col: Theme.secondary },
                { label: "Tertiary", col: Theme.tertiary },
                { label: "Surface", col: Theme.surfaceContainerHigh }
            ]
            delegate: SurfaceCard {
                required property var modelData
                Layout.preferredWidth: 1
                Layout.preferredHeight: 44
                padH: Theme.padSm
                padV: Theme.padSm - 1
                radius: Theme.radiusSm + 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        Layout.preferredWidth: 11
                        Layout.preferredHeight: 11
                        Layout.alignment: Qt.AlignVCenter
                        radius: 6
                        color: modelData.col
                        border.width: 1
                        border.color: Theme.subtleBorder
                    }
                    Text {
                        text: modelData.label
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}

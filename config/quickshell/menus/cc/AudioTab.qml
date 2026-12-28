import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    // Static cards (never inside a reactive Repeater so SliderBar keeps mouse grab while dragging)
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Text {
                text: root.cc.volMuted ? "󰖁  Output (Muted)" : "󰕾  Output"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: root.cc.volPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                Layout.alignment: Qt.AlignVCenter
            }

            TogglePill {
                active: !root.cc.volMuted
                activeText: "ON"
                inactiveText: "MUTE"
                onToggled: root.cc.runCmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
            }
        }

        SliderBar {
            value: root.cc.volPct
            fillColor: root.cc.volMuted ? Theme.fgDim : Theme.primary
            onDraggingChanged: root.cc.sliderDragging = dragging
            onMoved: (v) => root.cc.setVol(false, v, false)
            onCommitted: (v) => root.cc.setVol(false, v, true)
        }
    }

    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd
        contentSpacing: Theme.spaceSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Text {
                text: root.cc.micMuted ? "󰍭  Microphone (Muted)" : "󰍬  Microphone"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: root.cc.micPct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                color: Theme.fgDim
                Layout.alignment: Qt.AlignVCenter
            }

            TogglePill {
                active: !root.cc.micMuted
                activeText: "ON"
                inactiveText: "MUTE"
                onToggled: root.cc.runCmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
            }
        }

        SliderBar {
            value: root.cc.micPct
            fillColor: root.cc.micMuted ? Theme.fgDim : Theme.secondary
            onDraggingChanged: root.cc.sliderDragging = dragging
            onMoved: (v) => root.cc.setVol(true, v, false)
            onCommitted: (v) => root.cc.setVol(true, v, true)
        }
    }

    Repeater {
        model: [
            { title: "OUTPUT DEVICES", items: root.cc.audioSinks, def: root.cc.defaultSink, col: Theme.primary, iconOn: "󰕾", iconOff: "󰓃", cmd: "pactl set-default-sink " },
            { title: "INPUT DEVICES", items: root.cc.audioSources, def: root.cc.defaultSource, col: Theme.secondary, iconOn: "󰍬", iconOff: "󰍭", cmd: "pactl set-default-source " }
        ]
        delegate: ColumnLayout {
            id: group
            required property var modelData
            Layout.fillWidth: true
            spacing: Theme.spaceSm - 2

            SectionLabel { text: group.modelData.title }

            Repeater {
                model: group.modelData.items
                delegate: SurfaceCard {
                    required property var modelData
                    readonly property bool isCurrent: modelData.name === group.modelData.def
                    padH: Theme.padMd
                    padV: Theme.padSm - 1
                    radius: Theme.radiusSm + 2
                    interactive: true
                    active: isCurrent
                    activeBorderColor: group.modelData.col
                    baseColor: isCurrent ? Qt.rgba(group.modelData.col.r, group.modelData.col.g, group.modelData.col.b, 0.20) : Theme.ccCardBg
                    onClicked: root.cc.runCmd(group.modelData.cmd + "'" + modelData.name.replace(/'/g, "'\\''") + "'")

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceSm

                        Text {
                            text: isCurrent ? group.modelData.iconOn : group.modelData.iconOff
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: isCurrent ? group.modelData.col : Theme.fgDim
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: modelData.desc
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            color: Theme.fg
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: isCurrent
                            text: "Active"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            font.bold: true
                            color: group.modelData.col
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }
            }
        }
    }
}

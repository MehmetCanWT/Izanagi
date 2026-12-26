import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    required property var cc
    spacing: 8

    Repeater {
        model: [
            { src: false, label: cc.volMuted ? "󰖁  Output (Muted)" : "󰕾  Output", pct: cc.volPct, muted: cc.volMuted, col: Theme.primary },
            { src: true, label: cc.micMuted ? "󰍭  Microphone (Muted)" : "󰍬  Microphone", pct: cc.micPct, muted: cc.micMuted, col: Theme.secondary }
        ]
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredHeight: 74
            radius: 13
            color: Theme.ccCardBg
            border.width: 1
            border.color: Theme.ccCardBorder

            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                    Text { text: modelData.pct + "%"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                    TogglePill {
                        active: !modelData.muted
                        activeText: "ON"
                        inactiveText: "MUTE"
                        onToggled: cc.runCmd("wpctl set-mute " + (modelData.src ? "@DEFAULT_AUDIO_SOURCE@" : "@DEFAULT_AUDIO_SINK@") + " toggle")
                    }
                }
                SliderBar {
                    value: modelData.pct
                    fillColor: modelData.muted ? Theme.fgDim : modelData.col
                    onMoved: (v) => cc.setVol(modelData.src, v)
                }
            }
        }
    }

    // Output & Input device pickers
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: devCol.implicitHeight

        ColumnLayout {
            id: devCol
            width: parent.width
            spacing: 6

            Repeater {
                model: [
                    { title: "Output Devices", items: cc.audioSinks, def: cc.defaultSink, col: Theme.primary, iconOn: "󰕾", iconOff: "󰓃", cmd: "pactl set-default-sink " },
                    { title: "Input Devices", items: cc.audioSources, def: cc.defaultSource, col: Theme.secondary, iconOn: "󰍬", iconOff: "󰍭", cmd: "pactl set-default-source " }
                ]
                delegate: ColumnLayout {
                    id: group
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: group.modelData.title
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                        color: Theme.fgDim
                        Layout.topMargin: 2
                    }

                    Repeater {
                        model: group.modelData.items
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: modelData.name === group.modelData.def
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 9
                            color: active ? Qt.rgba(group.modelData.col.r, group.modelData.col.g, group.modelData.col.b, 0.22) : Theme.ccCardBg
                            border.width: 1
                            border.color: active ? group.modelData.col : Theme.ccCardBorder

                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                spacing: 8
                                Text { text: active ? group.modelData.iconOn : group.modelData.iconOff; font.family: Theme.fontFamily; font.pixelSize: 13; color: active ? group.modelData.col : Theme.fgDim }
                                Text { text: modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { visible: active; text: "Active"; font.family: Theme.fontFamily; font.pixelSize: 10; color: group.modelData.col }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: cc.runCmd(group.modelData.cmd + "'" + modelData.name.replace(/'/g, "'\\''") + "'")
                            }
                        }
                    }
                }
            }
        }
    }
}

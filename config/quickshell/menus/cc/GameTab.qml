import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    GameTelemetryService {
        id: svc
        active: root.cc.open && root.cc.activeTab === "game"
    }

    // Active game session & manual Game Mode toggle
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceMd

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusSm + 2
                color: svc.gameModeOn ? Qt.rgba(Theme.gameAccent.r, Theme.gameAccent.g, Theme.gameAccent.b, 0.20) : Theme.primaryContainer
                Text {
                    anchors.centerIn: parent
                    text: "󰊴"
                    color: svc.gameModeOn ? Theme.gameAccent : Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 19
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: svc.activeIsGame ? (svc.activeTitle || "Game session") : (svc.gameModeOn ? "Manual Game Mode" : "No game in focus")
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                }

                Text {
                    text: svc.activeIsGame
                        ? ("Per-game profile · " + svc.activeClass)
                        : "Default profile · click GAME pill to toggle"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                }
            }

            PillButton {
                text: svc.gameModeOn ? "GAME ON" : "GAME OFF"
                active: svc.gameModeOn
                activeBg: Qt.rgba(Theme.gameAccent.r, Theme.gameAccent.g, Theme.gameAccent.b, 0.18)
                activeFg: Theme.gameAccent
                activeBorder: Theme.gameAccent
                fontSize: Theme.fontXs
                minHeight: 28
                onClicked: svc.toggleGameMode()
            }
        }
    }

    SectionLabel {
        text: svc.activeIsGame ? ("PROFILE · " + svc.activeClass.toUpperCase()) : "DEFAULT GAME PROFILE"
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width < 360 ? 2 : 4
        rowSpacing: Theme.spaceSm
        columnSpacing: Theme.spaceSm

        Repeater {
            model: [
                { id: "stable", title: "Stable", sub: "VRR / HDR off" },
                { id: "adaptive", title: "Adaptive", sub: "VRR on" },
                { id: "latency", title: "Latency", sub: "Tearing on" },
                { id: "hdr", title: "HDR", sub: "Auto HDR on" }
            ]
            delegate: ActionTile {
                required property var modelData
                Layout.preferredWidth: 1
                label: modelData.title
                sublabel: modelData.sub
                active: svc.selectedProfile === modelData.id
                activeBg: Theme.primaryContainer
                activeFg: Theme.fgOnPrimaryContainer
                activeSubFg: Qt.rgba(Theme.fgOnPrimaryContainer.r, Theme.fgOnPrimaryContainer.g, Theme.fgOnPrimaryContainer.b, 0.80)
                padH: Theme.padXs + 2
                padV: Theme.padSm
                labelSize: Theme.fontSm
                sublabelSize: 9
                onClicked: svc.setProfile(modelData.id)
            }
        }
    }

    // Headroom status card
    SurfaceCard {
        padH: Theme.padMd
        padV: Theme.padSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Text {
                text: svc.headroomText
                color: svc.headroomWarn ? Theme.error : Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.bold: true
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: svc.vramLabel
                color: Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // Centered live GPU & CPU telemetry cards
    GridLayout {
        Layout.fillWidth: true
        columns: width < 320 ? 1 : 2
        rowSpacing: Theme.spaceSm
        columnSpacing: Theme.spaceSm

        MetricCard {
            Layout.preferredWidth: 1
            title: "GPU"
            value: svc.gpuState === "suspended"
                ? "Sleep"
                : (svc.live.gpu && svc.live.gpu.load !== null ? Math.round(svc.live.gpu.load) + "%" : "—")
            detail: svc.gpuState === "suspended"
                ? "D3cold power saving"
                : (svc.live.gpu && svc.live.gpu.temp !== null
                    ? Math.round(svc.live.gpu.temp) + "°C" + (svc.live.gpu.power !== null ? " · " + Math.round(svc.live.gpu.power) + "W" : "")
                    : "Telemetry unavailable")
            accent: svc.gpuState === "suspended"
                ? Theme.fgDim
                : (Number(svc.live.gpu && svc.live.gpu.temp) >= 85 ? Theme.error : Theme.gameAccent)
        }

        MetricCard {
            Layout.preferredWidth: 1
            title: "CPU TEMP"
            value: svc.live.cpu_temp !== null && svc.live.cpu_temp !== undefined ? Math.round(svc.live.cpu_temp) + "°C" : "—"
            detail: "System sensor"
            accent: Number(svc.live.cpu_temp) >= 95 ? Theme.error : Theme.primary
        }
    }

    FrameTraceCard {
        traceEnabled: svc.traceEnabled
        report: svc.report
        onToggleTrace: svc.toggleTrace()
    }
}

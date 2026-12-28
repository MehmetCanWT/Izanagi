import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

SurfaceCard {
    id: card
    required property bool traceEnabled
    required property var report
    signal toggleTrace()

    padH: Theme.padMd
    padV: Theme.padMd
    contentSpacing: Theme.spaceSm

    readonly property bool hasSeries: !!(report && report.available && report.frametime_series && report.frametime_series.length > 1)
    onReportChanged: frameChart.requestPaint()

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceSm

        Text {
            text: "FRAME TRACE"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.bold: true
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            elide: Text.ElideRight
        }

        PillButton {
            text: card.traceEnabled ? "AUTO ON" : "AUTO OFF"
            active: card.traceEnabled
            activeBg: Theme.primaryContainer
            activeFg: Theme.fgOnPrimaryContainer
            minHeight: 26
            fontSize: 9
            onClicked: card.toggleTrace()
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: (card.report && card.report.available)
            ? Math.round(card.report.fps_avg || 0) + " avg FPS  ·  " + Math.round(card.report.fps_1low || 0) + " 1% low  ·  peak " + Math.round(card.report.frametime_peak || 0) + " ms"
            : "No local session log yet · MangoHud trace starts with game-run"
        color: Theme.fgDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        wrapMode: Text.WordWrap
    }

    Canvas {
        id: frameChart
        Layout.fillWidth: true
        Layout.preferredHeight: card.hasSeries ? 56 : 0
        visible: card.hasSeries
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const values = (card.report && card.report.frametime_series) ? card.report.frametime_series : []
            if (values.length < 2) return
            const max = Math.max(16, ...values)
            ctx.strokeStyle = Theme.primary
            ctx.lineWidth = 1.5
            ctx.beginPath()
            for (let i = 0; i < values.length; i++) {
                const x = i * width / (values.length - 1)
                const y = height - Math.min(1, Number(values[i]) / max) * (height - 4) - 2
                if (i === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.stroke()
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }
}

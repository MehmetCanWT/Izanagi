import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceSm

    readonly property bool isCurrentMonth: root.cc.calYear === root.cc.nowDate.getFullYear() && root.cc.calMonth === root.cc.nowDate.getMonth()
    readonly property var cells: {
        const y = root.cc.calYear
        const m = root.cc.calMonth
        const first = new Date(y, m, 1)
        const off = (first.getDay() + 6) % 7
        const daysInMonth = new Date(y, m + 1, 0).getDate()
        const prevDays = new Date(y, m, 0).getDate()
        const total = Math.ceil((off + daysInMonth) / 7) * 7
        const arr = []
        for (let i = off - 1; i >= 0; i--) {
            arr.push({ day: prevDays - i, inMonth: false })
        }
        for (let d = 1; d <= daysInMonth; d++) {
            arr.push({ day: d, inMonth: true })
        }
        let next = 1
        while (arr.length < total) {
            arr.push({ day: next++, inMonth: false })
        }
        return arr
    }

    SurfaceCard {
        padH: Theme.padSm
        padV: Theme.padXs + 2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            PillButton {
                icon: "󰅁"
                hPad: 10
                minHeight: 30
                onClicked: {
                    const d = new Date(root.cc.calYear, root.cc.calMonth - 1, 1)
                    root.cc.calYear = d.getFullYear()
                    root.cc.calMonth = d.getMonth()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 30

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.cc.timeLocale.toString(new Date(root.cc.calYear, root.cc.calMonth, 1), "MMMM yyyy")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLg
                    font.bold: true
                    color: root.isCurrentMonth ? Theme.primary : Theme.fg
                    elide: Text.ElideRight
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.cc.calYear = root.cc.nowDate.getFullYear()
                        root.cc.calMonth = root.cc.nowDate.getMonth()
                    }
                }
            }

            PillButton {
                visible: !root.isCurrentMonth
                text: "Today"
                hPad: 8
                minHeight: 30
                fontSize: Theme.fontXs
                onClicked: {
                    root.cc.calYear = root.cc.nowDate.getFullYear()
                    root.cc.calMonth = root.cc.nowDate.getMonth()
                }
            }

            PillButton {
                icon: "󰅂"
                hPad: 10
                minHeight: 30
                onClicked: {
                    const d = new Date(root.cc.calYear, root.cc.calMonth + 1, 1)
                    root.cc.calYear = d.getFullYear()
                    root.cc.calMonth = d.getMonth()
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 7
        rowSpacing: Theme.spaceXs + 2
        columnSpacing: Theme.spaceXs + 2

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            delegate: Text {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 20
                Layout.fillHeight: false
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
                color: index >= 5 ? Theme.primary : Theme.fgDim
            }
        }

        Repeater {
            model: root.cells
            delegate: Rectangle {
                id: cell
                required property var modelData
                readonly property bool today: modelData.inMonth
                    && root.cc.calYear === root.cc.nowDate.getFullYear()
                    && root.cc.calMonth === root.cc.nowDate.getMonth()
                    && modelData.day === root.cc.nowDate.getDate()

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                Layout.minimumHeight: 36
                radius: Theme.radiusSm + 2
                color: today
                    ? Theme.primary
                    : (modelData.inMonth
                        ? (dayMa.containsMouse ? Theme.ccCardHoverBg : Theme.ccCardBg)
                        : Qt.rgba(Theme.ccCardBg.r, Theme.ccCardBg.g, Theme.ccCardBg.b, 0.35))
                border.width: 1
                border.color: today
                    ? Theme.ccActiveBorder
                    : (modelData.inMonth ? Theme.ccCardBorder : "transparent")
                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: cell.modelData.day
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(12, Math.min(18, Math.round(cell.height * 0.34)))
                    font.bold: cell.today
                    color: cell.today ? Theme.fgOnPrimary : (cell.modelData.inMonth ? Theme.fg : Theme.fgDim)
                    opacity: cell.modelData.inMonth ? 1.0 : 0.38
                }

                MouseArea {
                    id: dayMa
                    anchors.fill: parent
                    hoverEnabled: cell.modelData.inMonth
                }
            }
        }
    }
}

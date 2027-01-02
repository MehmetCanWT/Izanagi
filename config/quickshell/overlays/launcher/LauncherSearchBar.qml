import QtQuick
import QtQuick.Layouts
import "../.."

Rectangle {
    id: searchBar
    required property var svc
    required property bool open
    required property int gridCols
    property alias text: searchInput.text

    signal escapeRequested()
    signal stepRequested(int delta)
    signal cycleCategoryRequested(int dir)
    signal activateRequested()
    signal queryEdited(string text)

    function focusInput() { searchInput.forceActiveFocus() }

    Layout.fillWidth: true
    Layout.preferredHeight: 44
    radius: Theme.radiusMd + 2
    color: Theme.ccCardBg
    border.width: 1
    border.color: searchInput.activeFocus ? Theme.primary : Theme.ccCardBorder
    Behavior on border.color { ColorAnimation { duration: 120 } }

    MouseArea {
        anchors.fill: parent
        onClicked: searchInput.forceActiveFocus()
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
        spacing: Theme.spaceSm + 2

        Text {
            text: "󰍉"
            font.family: Theme.fontFamily
            font.pixelSize: 16
            color: Theme.primary
            Layout.alignment: Qt.AlignVCenter
        }

        TextInput {
            id: searchInput
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: Theme.fg
            clip: true
            focus: searchBar.open
            onTextChanged: searchBar.queryEdited(text)

            Keys.onPressed: (e) => {
                const len = searchBar.svc.model.values.length
                const cols = Math.max(1, searchBar.gridCols)
                if (e.key === Qt.Key_Escape) {
                    searchBar.escapeRequested()
                    e.accepted = true
                } else if (e.key === Qt.Key_Right) {
                    if (searchBar.svc.isGridMode && len > 0) { searchBar.stepRequested(1); e.accepted = true }
                } else if (e.key === Qt.Key_Left) {
                    if (searchBar.svc.isGridMode && len > 0) { searchBar.stepRequested(-1); e.accepted = true }
                } else if (e.key === Qt.Key_Down || (e.key === Qt.Key_N && (e.modifiers & Qt.ControlModifier))) {
                    if (len > 0) searchBar.stepRequested(searchBar.svc.isGridMode ? cols : 1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Up || (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier))) {
                    if (len > 0) searchBar.stepRequested(searchBar.svc.isGridMode ? -cols : -1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                    const dir = (e.key === Qt.Key_Backtab || (e.modifiers & Qt.ShiftModifier)) ? -1 : 1
                    searchBar.cycleCategoryRequested(dir)
                    e.accepted = true
                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    searchBar.activateRequested()
                    e.accepted = true
                }
            }

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: "Search apps... (> actions, = calc, @ windows, # colors)"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                color: Theme.fgDim
                visible: !searchInput.text
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: searchInput.text.length > 0
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            Layout.alignment: Qt.AlignVCenter
            radius: 11
            color: clrMa.containsMouse ? Theme.surfaceContainerHighest : "transparent"
            Text {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                color: Theme.fgDim
            }
            MouseArea {
                id: clrMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { searchInput.text = ""; searchInput.forceActiveFocus() }
            }
        }

        Rectangle {
            Layout.preferredWidth: escTxt.implicitWidth + 12
            Layout.preferredHeight: 22
            Layout.alignment: Qt.AlignVCenter
            radius: 6
            color: Theme.surfaceContainerHigh
            border.width: 1
            border.color: Theme.outlineVariant
            Text {
                id: escTxt
                anchors.centerIn: parent
                text: "Esc"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
            }
        }
    }
}

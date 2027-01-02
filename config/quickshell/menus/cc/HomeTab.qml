import QtQuick
import QtQuick.Layouts
import "../.."
import "home"

ColumnLayout {
    id: root
    required property var cc
    spacing: Theme.spaceMd

    HomeHeroCard { cc: root.cc }

    GridLayout {
        id: mainGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: width < 420 ? 1 : 2
        rowSpacing: Theme.spaceMd
        columnSpacing: Theme.spaceMd

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: mainGrid.columns === 1 ? -1 : 56
            Layout.fillHeight: true
            spacing: Theme.spaceMd

            HomeMediaCard { cc: root.cc }
            HomeClockCard { cc: root.cc }
        }

        HomeQuickGrid {
            cc: root.cc
            Layout.preferredWidth: mainGrid.columns === 1 ? -1 : 44
        }
    }
}

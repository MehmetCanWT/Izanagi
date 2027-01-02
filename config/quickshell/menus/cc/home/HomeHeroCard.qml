import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../.."

ClippingRectangle {
    id: hero
    required property var cc

    Layout.fillWidth: true
    Layout.preferredHeight: Math.max(128, heroCol.implicitHeight + Theme.padLg * 2)
    radius: Theme.radiusMd + 2
    color: Theme.ccCardBg
    contentUnderBorder: true
    border.width: 1
    border.color: Theme.ccCardBorder

    Image {
        anchors.fill: parent
        visible: hero.cc.wallpaperPath.length > 0
        source: hero.cc.wallpaperPath ? ("file://" + hero.cc.wallpaperPath) : ""
        sourceSize: Qt.size(540, 180)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.88) }
            GradientStop { position: 0.58; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.52) }
            GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.16) }
        }
    }

    ColumnLayout {
        id: heroCol
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Theme.padLg + 4
            rightMargin: Theme.padLg
        }
        spacing: 3

        Text {
            text: hero.cc.userName
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXl
            font.bold: true
            color: Theme.fg
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Text {
            text: hero.cc.userName + (hero.cc.hostName ? "@" + hero.cc.hostName : "")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            color: Theme.fgDim
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Item { Layout.preferredHeight: 4 }

        Text {
            visible: hero.cc.uptimeText.length > 0
            text: "Uptime · " + hero.cc.uptimeText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            color: Theme.fg
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Text {
            text: "Quickshell · " + hero.cc.wmText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            color: Theme.fgDim
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }

        Text {
            visible: hero.cc.kernelText.length > 0
            text: hero.cc.kernelText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            color: Theme.fgDim
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
        }
    }
}

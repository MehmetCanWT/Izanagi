import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Services.Notifications
import Quickshell.Widgets
import ".."

Item {
    id: toastWrap
    required property var notification
    readonly property bool hasImg: (notification.image || "").length > 0
    readonly property bool isCritical: notification.urgency === NotificationUrgency.Critical

    Layout.fillWidth: true
    implicitHeight: toastBody.implicitHeight + Theme.padMd * 2
    opacity: 1
    transform: Translate { id: toastSlide; y: 0 }

    Component.onCompleted: toastAnim.start()

    ParallelAnimation {
        id: toastAnim
        NumberAnimation { target: toastWrap; property: "opacity"; from: 0; to: 1; duration: 150; easing.type: Easing.OutCubic }
        NumberAnimation { target: toastSlide; property: "y"; from: -10; to: 0; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.m3Spring }
    }

    RectangularShadow {
        anchors.fill: toastCard
        radius: toastCard.radius
        blur: 18
        spread: 1
        offset: Qt.vector2d(0, 5)
        color: Theme.shadowColor
    }

    Rectangle {
        id: toastCard
        anchors.fill: parent
        radius: Theme.radiusMd + 2
        color: Theme.ccPanelBg
        border.width: 1
        border.color: toastWrap.isCritical ? Theme.error : Theme.ccCardBorder

        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: 10; bottomMargin: 10 }
            width: 3
            radius: 2
            color: toastWrap.isCritical ? Theme.error : Theme.primary
        }

        Timer {
            interval: toastWrap.notification.expireTimeout > 0 ? toastWrap.notification.expireTimeout : 4500
            running: true
            onTriggered: toastWrap.notification.dismiss()
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: toastWrap.notification.dismiss()
        }

        RowLayout {
            id: toastBody
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: Theme.padLg - 2
                rightMargin: Theme.padMd
            }
            spacing: Theme.spaceMd + 2

            ClippingRectangle {
                visible: toastWrap.hasImg
                Layout.preferredWidth: 46
                Layout.preferredHeight: 46
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusSm + 2
                color: Theme.surfaceContainerHigh
                contentUnderBorder: true
                border.width: 1
                border.color: Theme.ccCardBorder

                Image {
                    anchors.fill: parent
                    source: toastWrap.hasImg ? toastWrap.notification.image : ""
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: toastWrap.notification.summary || toastWrap.notification.appName || "Notification"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                        color: Theme.fg
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: (toastWrap.notification.appName || "").length > 0
                        text: toastWrap.notification.appName || ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        color: Theme.primary
                    }

                    Text {
                        text: "󰅖"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        color: Theme.fgDim
                    }
                }

                Text {
                    visible: (toastWrap.notification.body || "").length > 0
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: toastWrap.notification.body || ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    color: Theme.fgDim
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }
    }
}

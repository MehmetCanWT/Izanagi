import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import ".."

// Pure visual, zero-text Wallpaper Selector controlled via WASD / arrows
Scope {
    id: root
    property bool open: false
    property string focusRow: "cards" // "cards" | "dots" (W / S)

    readonly property string currentPath: (svc.wallpapers.length > 0 && carousel.currentIndex >= 0 && carousel.currentIndex < svc.wallpapers.length)
        ? svc.wallpapers[carousel.currentIndex] : ""

    WallpaperService {
        id: svc
        onScanned: {
            if (svc.wallpapers.length > 0) {
                carousel.currentIndex = 0
                svc.fetchSwatches(svc.wallpapers[0])
            }
        }
    }

    onOpenChanged: {
        if (!open) {
            svc.clear()
            focusRow = "cards"
            backdrop.reset()
            Qt.callLater(gc)
        }
    }

    onCurrentPathChanged: {
        if (open && currentPath.length > 0) svc.fetchSwatches(currentPath)
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void {
            if (!root.open) {
                root.focusRow = "cards"
                svc.scan()
                root.open = true
                wpFocusTimer.restart()
            } else {
                root.open = false
            }
        }
        function closeIfOpen(): bool {
            if (root.open) { root.open = false; return true }
            return false
        }
    }

    function applyCurrent(path) {
        const target = path || root.currentPath
        if (!target) return
        svc.apply(target)
        root.open = false
    }

    function stepHorizontal(delta) {
        if (root.focusRow === "dots") {
            if (svc.swatches.length > 0) {
                svc.seedIdx = (svc.seedIdx + delta + svc.swatches.length) % svc.swatches.length
            }
            return
        }
        if (svc.wallpapers.length > 0) {
            if (delta > 0) carousel.incrementCurrentIndex()
            else carousel.decrementCurrentIndex()
        }
    }

    function randomize() {
        if (svc.wallpapers.length <= 1) return
        let next = Math.floor(Math.random() * svc.wallpapers.length)
        if (next === carousel.currentIndex) next = (next + 1) % svc.wallpapers.length
        carousel.currentIndex = next
    }

    PanelWindow {
        id: win
        visible: root.open || stage.opacity > 0.01
        onVisibleChanged: if (visible && root.open) wpFocusTimer.restart()
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Timer {
            id: wpFocusTimer
            interval: 25
            repeat: false
            onTriggered: if (root.open) stage.forceActiveFocus()
        }

        WallpaperBackdrop {
            id: backdrop
            anchors.fill: parent
            open: root.open
            stageOpacity: stage.opacity
            currentPath: root.currentPath
            portraitMap: svc.portraitMap
        }

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        Item {
            id: stage
            anchors.centerIn: parent
            width: Math.max(320, Math.min(parent.width - 36, 1680))
            height: Math.max(280, Math.min(parent.height - 64, 496))
            focus: root.open
            opacity: root.open ? 1.0 : 0.0

            readonly property int cardBaseW: Math.max(240, Math.min(600, Math.round(width * 0.42)))
            readonly property int cardBaseH: Math.max(180, Math.min(360, Math.round(cardBaseW * 0.6)))
            readonly property int pathInset: Math.min(220, Math.round(width * 0.14))

            Behavior on opacity { NumberAnimation { duration: root.open ? 180 : 120; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: (m) => m.accepted = true
                onWheel: (w) => root.stepHorizontal((w.angleDelta.y < 0 || w.angleDelta.x < 0) ? 1 : -1)
            }

            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape) { root.open = false; e.accepted = true }
                else if (e.key === Qt.Key_A || e.key === Qt.Key_Left || e.key === Qt.Key_H) { root.stepHorizontal(-1); e.accepted = true }
                else if (e.key === Qt.Key_D || e.key === Qt.Key_Right || e.key === Qt.Key_L) { root.stepHorizontal(1); e.accepted = true }
                else if (e.key === Qt.Key_W || e.key === Qt.Key_Up) { root.focusRow = "cards"; e.accepted = true }
                else if (e.key === Qt.Key_S || e.key === Qt.Key_Down) { root.focusRow = "dots"; e.accepted = true }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                    root.applyCurrent(root.currentPath)
                    e.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 24

                PathView {
                    id: carousel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: false
                    model: svc.wallpapers
                    pathItemCount: Math.min(5, Math.max(1, svc.wallpapers.length))
                    preferredHighlightBegin: 0.5
                    preferredHighlightEnd: 0.5
                    highlightRangeMode: PathView.StrictlyEnforceRange
                    highlightMoveDuration: 230
                    snapMode: PathView.SnapToItem
                    cacheItemCount: 2

                    path: Path {
                        startX: stage.pathInset; startY: carousel.height / 2
                        PathAttribute { name: "cardScale"; value: 0.62 }
                        PathAttribute { name: "cardOpacity"; value: 0.58 }
                        PathAttribute { name: "cardZ"; value: 1 }

                        PathLine { x: carousel.width / 2; y: carousel.height / 2 }
                        PathAttribute { name: "cardScale"; value: 1.0 }
                        PathAttribute { name: "cardOpacity"; value: 1.0 }
                        PathAttribute { name: "cardZ"; value: 20 }

                        PathLine { x: carousel.width - stage.pathInset; y: carousel.height / 2 }
                        PathAttribute { name: "cardScale"; value: 0.62 }
                        PathAttribute { name: "cardOpacity"; value: 0.58 }
                        PathAttribute { name: "cardZ"; value: 1 }
                    }

                    delegate: Item {
                        required property string modelData
                        required property int index
                        readonly property bool isCurrent: PathView.isCurrentItem
                        readonly property bool isPortrait: !!(svc.portraitMap[modelData])
                        readonly property real aspect: svc.aspectMap[modelData] || (stage.cardBaseW / stage.cardBaseH)
                        readonly property real cardW: isPortrait ? Math.max(180, Math.min(stage.cardBaseW, Math.round(stage.cardBaseH * aspect))) : stage.cardBaseW
                        readonly property bool ringFocused: isCurrent && root.focusRow === "cards"

                        width: stage.cardBaseW
                        height: stage.cardBaseH
                        scale: PathView.cardScale ?? 1.0
                        opacity: PathView.cardOpacity ?? 1.0
                        z: PathView.cardZ ?? 1

                        RectangularShadow {
                            visible: isCurrent
                            anchors.fill: cardClip
                            radius: Theme.radiusXl
                            blur: 36
                            spread: 2
                            offset: Qt.vector2d(0, 12)
                            color: Qt.rgba(0, 0, 0, 0.65)
                        }

                        ClippingRectangle {
                            id: cardClip
                            anchors.centerIn: parent
                            width: parent.cardW
                            height: stage.cardBaseH
                            radius: Theme.radiusXl
                            color: Theme.surfaceContainerLowest

                            Image {
                                anchors.fill: parent
                                source: root.open ? ("file://" + modelData) : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize: isPortrait ? Qt.size(480, 720) : Qt.size(640, 384)
                            }
                        }

                        Rectangle {
                            anchors.fill: cardClip
                            radius: Theme.radiusXl
                            color: "transparent"
                            border.width: ringFocused ? 2 : 1
                            border.color: ringFocused ? Theme.primary : Theme.outlineVariant
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                        }

                        MouseArea {
                            anchors.fill: cardClip
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.focusRow = "cards"
                                if (isCurrent) root.applyCurrent(modelData)
                                else carousel.currentIndex = index
                            }
                            onDoubleClicked: root.applyCurrent(modelData)
                        }
                    }
                }

                WallpaperDock {
                    swatches: svc.swatches
                    seedIdx: svc.seedIdx
                    dotsFocused: root.focusRow === "dots"
                    onSwatchPicked: (idx) => { root.focusRow = "dots"; svc.seedIdx = idx }
                    onRandomizeRequested: root.randomize()
                    onApplyRequested: root.applyCurrent(root.currentPath)
                }
            }
        }
    }
}

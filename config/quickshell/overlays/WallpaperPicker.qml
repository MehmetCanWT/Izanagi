import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import ".."

// Pure visual, zero-text, zero-category Wallpaper Selector controlled via WASD / arrows
Scope {
    id: root
    property bool open: false
    property var wallpapers: []
    property var aspectMap: ({})
    property var portraitMap: ({})
    property string activeWallpaper: ""
    property var swatches: []
    property int seedIdx: 0
    property string focusRow: "cards" // "cards" | "dots" (W / S)
    property string bgSrcA: ""
    property string bgSrcB: ""
    property int bgFront: 0 // 0 = A visible, 1 = B visible

    readonly property string currentPath: (wallpapers.length > 0 && carousel.currentIndex >= 0 && carousel.currentIndex < wallpapers.length)
        ? wallpapers[carousel.currentIndex] : ""

    onOpenChanged: {
        if (!open) {
            wallpapers = []
            aspectMap = ({})
            portraitMap = ({})
            swatches = []
            focusRow = "cards"
            bgSrcA = ""
            bgSrcB = ""
            bgFront = 0
            Qt.callLater(gc)
        }
    }

    onCurrentPathChanged: {
        if (!open || currentPath.length === 0) return
        swatchDebounce.restart()
        const url = "file://" + currentPath
        if (bgSrcA === "" && bgSrcB === "") {
            bgSrcA = url
            bgFront = 0
        } else if (bgFront === 0 && bgSrcA !== url) {
            if (bgSrcB === url && bgImgB.status === Image.Ready) bgFront = 1
            else bgSrcB = url
        } else if (bgFront === 1 && bgSrcB !== url) {
            if (bgSrcA === url && bgImgA.status === Image.Ready) bgFront = 0
            else bgSrcA = url
        }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void {
            if (!root.open) {
                root.focusRow = "cards"
                root.seedIdx = 0
                scanProc.running = true
                root.open = true
            } else {
                root.open = false
            }
        }
        function closeIfOpen(): bool {
            if (root.open) { root.open = false; return true }
            return false
        }
    }

    function applyWallpaper(path) {
        if (!path) return
        applyProc.command = [
            Quickshell.env("HOME") + "/.local/bin/apply-wallpaper",
            path,
            "--seed", String(root.seedIdx)
        ]
        applyProc.running = true
        root.open = false
    }

    function stepHorizontal(delta) {
        if (root.focusRow === "dots") {
            if (root.swatches.length > 0) {
                root.seedIdx = (root.seedIdx + delta + root.swatches.length) % root.swatches.length
            }
            return
        }
        if (root.wallpapers.length > 0) {
            if (delta > 0) carousel.incrementCurrentIndex()
            else carousel.decrementCurrentIndex()
        }
    }

    function randomize() {
        if (root.wallpapers.length <= 1) return
        let next = Math.floor(Math.random() * root.wallpapers.length)
        if (next === carousel.currentIndex) next = (next + 1) % root.wallpapers.length
        carousel.currentIndex = next
    }

    Timer {
        id: swatchDebounce
        interval: 90
        repeat: false
        onTriggered: {
            if (!root.open || !root.currentPath) return
            swatchProc.command = [Quickshell.env("HOME") + "/.local/bin/wp-colors", root.currentPath]
            swatchProc.running = true
        }
    }

    Process {
        id: swatchProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim())
                    if (Array.isArray(arr)) {
                        root.swatches = arr
                        if (root.seedIdx >= arr.length) root.seedIdx = 0
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: scanProc
        command: [
            "sh", "-c",
            "cur=$(python3 -c 'import json,os; p=os.path.expanduser(\"~/.local/state/izanagi/palette.json\"); print(json.load(open(p)).get(\"wallpaper\",\"\"))' 2>/dev/null || true); " +
            "[ -z \"$cur\" ] && cur=$(sed -n 's/^[[:space:]]*path[[:space:]]*=[[:space:]]*//p' \"$HOME/.config/hypr/hyprpaper.conf\" 2>/dev/null | head -n1); " +
            "cur=${cur/#\\~/$HOME}; " +
            "printf 'ACTIVE:%s\\n' \"$cur\"; " +
            "if command -v vipsheader >/dev/null 2>&1; then " +
            "  find -L \"$HOME/Pictures/Wallpapers\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort | xargs -r -d '\\n' vipsheader 2>/dev/null; " +
            "else " +
            "  find -L \"$HOME/Pictures/Wallpapers\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort; " +
            "fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = this.text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
                const list = []
                const pmap = ({})
                const amap = ({})
                for (let i = 0; i < raw.length; i++) {
                    const line = raw[i]
                    if (line.startsWith("ACTIVE:")) {
                        root.activeWallpaper = line.slice(7).trim()
                        continue
                    }
                    const m = line.match(/^(.+?):\s+(\d+)x(\d+)\s/)
                    if (m) {
                        const p = m[1].trim()
                        const w = parseInt(m[2], 10)
                        const h = parseInt(m[3], 10)
                        list.push(p)
                        if (w > 0 && h > 0) {
                            amap[p] = w / h
                            if ((w * 100) < (h * 115)) pmap[p] = true
                        }
                    } else {
                        list.push(line)
                    }
                }
                // Fisher-Yates shuffle on every open for fresh random order
                for (let i = list.length - 1; i > 0; i--) {
                    const j = Math.floor(Math.random() * (i + 1))
                    const tmp = list[i]
                    list[i] = list[j]
                    list[j] = tmp
                }
                root.aspectMap = amap
                root.portraitMap = pmap
                root.wallpapers = list
                if (list.length > 0) {
                    carousel.currentIndex = 0
                    swatchDebounce.restart()
                }
            }
        }
    }

    Process { id: applyProc }

    PanelWindow {
        id: win
        visible: root.open || stage.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // Solid base behind crossfade so applied desktop wallpaper never flashes through
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.96 * stage.opacity)
        }

        // Double-buffered blurred live backdrop (portrait shows full uncropped preview over ambient blur)
        Item {
            id: bgBufA
            readonly property bool isP: !!(root.portraitMap[root.bgSrcA.replace(/^file:\/\//, "")])
            anchors.fill: parent
            opacity: (root.bgFront === 0 ? 1.0 : 0.0) * stage.opacity
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Image {
                id: bgImgA
                anchors.fill: parent
                source: root.bgSrcA
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(480, 270)
                asynchronous: true
                cache: true
                visible: false
                onStatusChanged: if (status === Image.Ready && root.open && source.toString() === ("file://" + root.currentPath)) root.bgFront = 0
            }
            MultiEffect {
                anchors.fill: parent
                source: bgImgA
                blurEnabled: true
                blur: 0.72
                blurMax: 36
            }
            Image {
                visible: bgBufA.isP
                anchors.fill: parent
                source: bgBufA.isP ? root.bgSrcA : ""
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(720, 1080)
                asynchronous: true
                cache: true
                opacity: 0.42
            }
        }
        Item {
            id: bgBufB
            readonly property bool isP: !!(root.portraitMap[root.bgSrcB.replace(/^file:\/\//, "")])
            anchors.fill: parent
            opacity: (root.bgFront === 1 ? 1.0 : 0.0) * stage.opacity
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Image {
                id: bgImgB
                anchors.fill: parent
                source: root.bgSrcB
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(480, 270)
                asynchronous: true
                cache: true
                visible: false
                onStatusChanged: if (status === Image.Ready && root.open && source.toString() === ("file://" + root.currentPath)) root.bgFront = 1
            }
            MultiEffect {
                anchors.fill: parent
                source: bgImgB
                blurEnabled: true
                blur: 0.72
                blurMax: 36
            }
            Image {
                visible: bgBufB.isP
                anchors.fill: parent
                source: bgBufB.isP ? root.bgSrcB : ""
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(720, 1080)
                asynchronous: true
                cache: true
                opacity: 0.42
            }
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.02, 0.03, 0.06, 0.44 * stage.opacity)
        }

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        Item {
            id: stage
            anchors.centerIn: parent
            width: Math.min(parent.width - 36, 1680)
            height: 490
            focus: root.open
            opacity: root.open ? 1.0 : 0.0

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
                    if (root.currentPath) root.applyWallpaper(root.currentPath)
                    e.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 26

                // Pure image carousel (zero text)
                PathView {
                    id: carousel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: false
                    model: root.wallpapers
                    pathItemCount: Math.min(5, Math.max(1, root.wallpapers.length))
                    preferredHighlightBegin: 0.5
                    preferredHighlightEnd: 0.5
                    highlightRangeMode: PathView.StrictlyEnforceRange
                    highlightMoveDuration: 230
                    snapMode: PathView.SnapToItem
                    cacheItemCount: 2

                    path: Path {
                        startX: 220; startY: carousel.height / 2
                        PathAttribute { name: "cardScale"; value: 0.62 }
                        PathAttribute { name: "cardOpacity"; value: 0.58 }
                        PathAttribute { name: "cardZ"; value: 1 }

                        PathLine { x: carousel.width / 2; y: carousel.height / 2 }
                        PathAttribute { name: "cardScale"; value: 1.0 }
                        PathAttribute { name: "cardOpacity"; value: 1.0 }
                        PathAttribute { name: "cardZ"; value: 20 }

                        PathLine { x: carousel.width - 220; y: carousel.height / 2 }
                        PathAttribute { name: "cardScale"; value: 0.62 }
                        PathAttribute { name: "cardOpacity"; value: 0.58 }
                        PathAttribute { name: "cardZ"; value: 1 }
                    }

                    delegate: Item {
                        required property string modelData
                        required property int index
                        readonly property bool isCurrent: PathView.isCurrentItem
                        readonly property bool isPortrait: !!(root.portraitMap[modelData])
                        readonly property real aspect: root.aspectMap[modelData] || (600 / 360)
                        readonly property real cardW: isPortrait ? Math.max(200, Math.min(600, Math.round(360 * aspect))) : 600
                        readonly property bool ringFocused: isCurrent && root.focusRow === "cards"

                        width: 600
                        height: 360
                        scale: PathView.cardScale ?? 1.0
                        opacity: PathView.cardOpacity ?? 1.0
                        z: PathView.cardZ ?? 1

                        RectangularShadow {
                            visible: isCurrent
                            anchors.fill: cardClip
                            radius: 20
                            blur: 36
                            spread: 2
                            offset: Qt.vector2d(0, 12)
                            color: Qt.rgba(0, 0, 0, 0.65)
                        }

                        ClippingRectangle {
                            id: cardClip
                            anchors.centerIn: parent
                            width: parent.cardW
                            height: 360
                            radius: 20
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
                            radius: 20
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
                                if (isCurrent) root.applyWallpaper(modelData)
                                else carousel.currentIndex = index
                            }
                            onDoubleClicked: root.applyWallpaper(modelData)
                        }
                    }
                }

                // Pure icon + swatch dock (strictly zero text)
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: dockRow.implicitWidth + 28
                    implicitHeight: 48
                    radius: 24
                    color: Theme.glassElevated
                    border.width: 1
                    border.color: root.focusRow === "dots" ? Theme.primary : Theme.outlineVariant

                    RowLayout {
                        id: dockRow
                        anchors.centerIn: parent
                        spacing: 12

                        Row {
                            spacing: 10
                            Repeater {
                                model: root.swatches
                                delegate: Rectangle {
                                    required property string modelData
                                    required property int index
                                    readonly property bool sel: root.seedIdx === index
                                    readonly property bool dotFocus: sel && root.focusRow === "dots"
                                    width: sel ? 22 : 16
                                    height: sel ? 22 : 16
                                    radius: width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: modelData
                                    border.width: dotFocus ? 3 : (sel ? 2 : 1)
                                    border.color: sel ? "#ffffff" : Qt.rgba(1, 1, 1, 0.28)
                                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.focusRow = "dots"
                                            root.seedIdx = index
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: root.swatches.length > 0
                            Layout.preferredWidth: 1; Layout.preferredHeight: 20
                            color: Qt.rgba(1, 1, 1, 0.22)
                        }

                        Rectangle {
                            Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 16
                            color: diceMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "󰒝"
                                font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.fg
                            }
                            MouseArea {
                                id: diceMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.randomize()
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                            color: Theme.primary
                            Text {
                                anchors.centerIn: parent
                                text: "󰄬"
                                font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.fgOnPrimary
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.currentPath) root.applyWallpaper(root.currentPath)
                            }
                        }
                    }
                }
            }
        }
    }
}

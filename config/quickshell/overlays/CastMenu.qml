import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../components"

Scope {
    id: root
    property bool open: false
    property string mode: "mirror" // "mirror" | "screen"
    property bool loading: false
    property bool vmonOn: false
    property bool keepScreenOn: false
    property string rotationMode: "auto" // "auto" | "0" | "90" | "180" | "270"
    property var devices: []

    function cycleRotation() {
        const order = ["auto", "0", "90", "180", "270"]
        const idx = order.indexOf(root.rotationMode)
        root.rotationMode = order[(idx + 1) % order.length]
    }

    function rotationLabel() {
        return root.rotationMode === "auto" ? "Auto" : (root.rotationMode + "°")
    }

    function rotateAndroidDevice(serial) {
        Quickshell.execDetached([
            "bash", "-c",
            'adb -s "$1" shell "settings put system accelerometer_rotation 0; r=$(settings get system user_rotation 2>/dev/null | tr -d \\r); settings put system user_rotation $((( ${r:-0} + 1 ) % 4))" </dev/null >/dev/null 2>&1 || true',
            "_", serial
        ])
    }

    function openMirror(): void {
        root.mode = "mirror"
        root.open = true
        root.refresh()
    }

    function openSecondScreen(): void {
        root.mode = "screen"
        root.open = true
        root.refresh()
    }

    function toggle(): void {
        if (root.open) root.open = false
        else root.openMirror()
    }

    function closeIfOpen(): bool {
        if (root.open) {
            root.open = false
            return true
        }
        return false
    }

    IpcHandler {
        target: "cast"
        function openMirror(): void { root.openMirror() }
        function openSecondScreen(): void { root.openSecondScreen() }
        function toggle(): void { root.toggle() }
        function closeIfOpen(): bool { return root.closeIfOpen() }
    }

    function refresh() {
        root.loading = true
        scanProc.running = true
    }

    function launchDevice(dev) {
        root.open = false
        if (root.mode === "mirror") {
            const cmd = [Quickshell.env("HOME") + "/.local/bin/phone-mirror", dev.serial]
            if (root.keepScreenOn) cmd.push("--keep-screen-on")
            if (root.rotationMode !== "auto") cmd.push("--rotate=" + root.rotationMode)
            Quickshell.execDetached(cmd)
        } else {
            const trMap = { "auto": "0", "0": "0", "90": "1", "180": "2", "270": "3" }
            const cmd = [
                Quickshell.env("HOME") + "/.local/bin/virtual-monitor",
                "start",
                dev.landscapeMode || "1600x900@60",
                "--transform=" + (trMap[root.rotationMode] || "0")
            ]
            if (dev.serial && dev.serial.length > 0) cmd.push("--serial=" + dev.serial)
            Quickshell.execDetached(cmd)
        }
    }

    function stopSecondScreen() {
        root.vmonOn = false
        root.open = false
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/virtual-monitor", "stop"])
    }

    Process {
        id: scanProc
        command: [
            "bash", "-c",
            'vm=$("$HOME/.local/bin/virtual-monitor" status 2>/dev/null || echo off); ' +
            'printf "VMON:%s\n" "$vm"; ' +
            'command -v adb >/dev/null 2>&1 || exit 0; ' +
            'adb start-server >/dev/null 2>&1 || true; ' +
            'while IFS= read -r ep; do ' +
            '  [ -n "$ep" ] && timeout 1 adb connect "$ep" >/dev/null 2>&1 || true; ' +
            'done < <(adb mdns services 2>/dev/null | awk "/_adb-tls-connect\\._tcp/ {print \\$NF}"); ' +
            'tmpdir=$(mktemp -d); trap "rm -rf \\"$tmpdir\\"" EXIT; ' +
            'idx=0; ' +
            'while IFS= read -r line; do ' +
            '  [ -n "$line" ] || continue; ' +
            '  serial="${line%% *}"; ' +
            '  state=$(printf "%s" "$line" | awk "{print \\$2}"); ' +
            '  [ "$state" = "device" ] || continue; ' +
            '  hint_model=$(printf "%s" "$line" | grep -oE "model:[^ ]+" | cut -d: -f2 | tr _ -); ' +
            '  idx=$((idx + 1)); outf="$tmpdir/$idx.dev"; ' +
            '  ( ' +
            '    raw=$(timeout 4 adb -s "$serial" shell "getprop ro.serialno; echo ---; settings get global device_name; echo ---; getprop ro.product.model; echo ---; getprop ro.build.characteristics; echo ---; wm size" </dev/null 2>/dev/null | tr -d "\\r" || true); ' +
            '    hwserial=$(printf "%s\\n" "$raw" | awk "NR==1{print}"); ' +
            '    dname=$(printf "%s\\n" "$raw" | awk "/^---$/{c++;next} c==1{print; exit}"); ' +
            '    model=$(printf "%s\\n" "$raw" | awk "/^---$/{c++;next} c==2{print; exit}"); ' +
            '    chars=$(printf "%s\\n" "$raw" | awk "/^---$/{c++;next} c==3{print; exit}"); ' +
            '    wmsize=$(printf "%s\\n" "$raw" | awk "/Physical size:/{print \\$NF; exit}"); ' +
            '    [ -n "$model" ] || model="$hint_model"; ' +
            '    clean=""; ' +
            '    case "$model" in ' +
            '      SM-X510*|SM-X516*) clean="Tab S9 FE" ;; ' +
            '      SM-S731*) clean="S25 FE" ;; ' +
            '      SM-X610*|SM-X616*) clean="Tab S9 FE+" ;; ' +
            '      SM-X710*|SM-X716*) clean="Tab S9" ;; ' +
            '      SM-X810*|SM-X816*) clean="Tab S9+" ;; ' +
            '      SM-X910*|SM-X916*) clean="Tab S9 Ultra" ;; ' +
            '    esac; ' +
            '    if [ -z "$clean" ]; then ' +
            '      if [ -n "$dname" ] && [ "$dname" != "null" ]; then clean="$dname"; else clean="$model"; fi; ' +
            '    fi; ' +
            '    kind="phone"; ' +
            '    if [[ "$chars" == *tablet* ]] || [[ "$model" == SM-X* ]] || [[ "$model" == SM-T* ]]; then kind="tablet"; fi; ' +
            '    tr="usb"; ' +
            '    if [[ "$serial" == *:* || "$serial" == *._adb-tls-connect._tcp* ]]; then tr="wifi"; fi; ' +
            '    lmode="1600x900@60"; ' +
            '    if [[ "$wmsize" =~ ^([0-9]+)x([0-9]+)$ ]]; then ' +
            '      w=${BASH_REMATCH[1]}; h=${BASH_REMATCH[2]}; ' +
            '      if [ "$h" -gt "$w" ]; then tmp=$w; w=$h; h=$tmp; fi; ' +
            '      if [ "$w" -gt 1600 ]; then ' +
            '        h=$(( (h * 1600 / w + 1) / 2 * 2 )); w=1600; ' +
            '      fi; ' +
            '      lmode="${w}x${h}@60"; ' +
            '    elif [ "$kind" = "tablet" ]; then ' +
            '      lmode="1600x1000@60"; ' +
            '    fi; ' +
            '    key="${hwserial:-${model}_$tr}"; ' +
            '    printf "%s|%s|%s|%s|%s|%s|%s\\n" "$key" "$serial" "$clean" "$model" "$kind" "$tr" "$lmode" > "$outf"; ' +
            '  ) & ' +
            'done < <(adb devices -l 2>/dev/null | tail -n +2); ' +
            'wait; ' +
            'declare -A seen; ' +
            'for f in "$tmpdir"/*.dev; do ' +
            '  [ -f "$f" ] || continue; ' +
            '  IFS="|" read -r key serial clean model kind tr lmode < "$f"; ' +
            '  [ -z "${seen[$key]:-}" ] || continue; ' +
            '  seen[$key]=1; ' +
            '  printf "DEV:%s|%s|%s|%s|%s|%s\\n" "$serial" "$clean" "$model" "$kind" "$tr" "$lmode"; ' +
            'done'
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                const lines = this.text.split("\n")
                const list = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line.startsWith("VMON:")) {
                        root.vmonOn = line.slice(5).trim() === "on"
                    } else if (line.startsWith("DEV:")) {
                        const p = line.slice(4).split("|")
                        if (p.length >= 6) {
                            list.push({
                                serial: p[0],
                                name: p[1],
                                model: p[2],
                                kind: p[3],
                                transport: p[4],
                                landscapeMode: p[5]
                            })
                        }
                    }
                }
                root.devices = list
            }
        }
    }

    PanelWindow {
        visible: root.open || card.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#66000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 390
            height: col.implicitHeight + 28
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.border
            focus: root.open
            opacity: root.open ? 1.0 : 0.0
            scale: root.open ? 1.0 : 0.96

            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: (mouse) => mouse.accepted = true
            }

            Keys.onEscapePressed: root.open = false

            ColumnLayout {
                id: col
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 14
                }
                spacing: 10

                // Header + Mode Tabs
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { key: "mirror", label: "󰄜  Mirror" },
                            { key: "screen", label: "󰍹  2nd Screen" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: root.mode === modelData.key
                            Layout.fillWidth: true
                            height: 32
                            radius: 9
                            color: active ? Theme.primaryContainer : (tabMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
                            border.width: active ? 1 : 0
                            border.color: Theme.accent
                            Behavior on color { ColorAnimation { duration: 110 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: active
                                color: active ? "#ffffff" : Theme.textDim
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.mode = modelData.key
                            }
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 9
                        color: refMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            anchors.centerIn: parent
                            text: root.loading ? "󰑐" : "󰑓"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: "#ffffff"
                        }

                        MouseArea {
                            id: refMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.refresh()
                        }
                    }
                }

                // Subtitle + Option
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: root.mode === "mirror"
                            ? (root.keepScreenOn ? "Yansıtma · Telefon ekranı açık" : "Yansıtma · AMOLED ekran kapalı")
                            : "2. Monitör (WayVNC)"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textDim
                    }

                    Rectangle {
                        width: rotTxt.implicitWidth + 14
                        height: 22
                        radius: 11
                        color: rotPillMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        border.width: root.rotationMode !== "auto" ? 1 : 0
                        border.color: Theme.accent
                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            id: rotTxt
                            anchors.centerIn: parent
                            text: "󰑵  " + root.rotationLabel()
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.bold: true
                            color: root.rotationMode !== "auto" ? Theme.accent : "#ffffff"
                        }

                        MouseArea {
                            id: rotPillMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.cycleRotation()
                        }
                    }

                    TogglePill {
                        visible: root.mode === "mirror"
                        pillWidth: 74
                        pillHeight: 22
                        active: !root.keepScreenOn
                        activeText: "AMOLED Off"
                        inactiveText: "Screen On"
                        onToggled: root.keepScreenOn = !root.keepScreenOn
                    }
                }

                // Active Virtual Monitor banner + Stop button
                Rectangle {
                    visible: root.mode === "screen" && root.vmonOn
                    Layout.fillWidth: true
                    height: 38
                    radius: 10
                    color: Theme.primaryContainer
                    border.width: 1
                    border.color: Theme.accent

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: "󰍹  Sanal monitör aktif (port 5900)"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                            color: "#ffffff"
                        }

                        Rectangle {
                            width: 68
                            height: 24
                            radius: 7
                            color: stopMouse.containsMouse ? Theme.error : Theme.surfaceContainer
                            Behavior on color { ColorAnimation { duration: 110 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Kapat"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                                color: "#ffffff"
                            }

                            MouseArea {
                                id: stopMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.stopSecondScreen()
                            }
                        }
                    }
                }

                // Connected Devices List
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.devices
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 48
                            radius: 10
                            color: devMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                            border.width: 1
                            border.color: devMouse.containsMouse ? Theme.accent : "#18ffffff"
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }

                            MouseArea {
                                id: devMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.launchDevice(modelData)
                            }

                            RowLayout {
                                z: 2
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                spacing: 10

                                Text {
                                    text: modelData.kind === "tablet" ? "" : ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 20
                                    color: Theme.accent
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: modelData.name
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: "#ffffff"
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: root.mode === "screen"
                                            ? (modelData.landscapeMode + " · " + (modelData.transport === "wifi" ? "Wi-Fi" : "USB"))
                                            : (modelData.model + " · " + (modelData.transport === "wifi" ? "Wi-Fi" : "USB"))
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                Text {
                                    text: modelData.transport === "wifi" ? "󰖩" : "󰕓"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    color: Theme.secondary
                                }

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 7
                                    z: 2
                                    color: rotDevMouse.containsMouse ? Theme.surfaceContainerHighest : "#22ffffff"
                                    Behavior on color { ColorAnimation { duration: 110 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰑵"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        color: "#ffffff"
                                    }

                                    MouseArea {
                                        id: rotDevMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: root.rotateAndroidDevice(modelData.serial)
                                    }
                                }
                            }
                        }
                    }

                    // Fallback Generic LAN option for 2nd Screen
                    Rectangle {
                        visible: root.mode === "screen"
                        Layout.fillWidth: true
                        height: 42
                        radius: 10
                        color: lanMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                        border.width: 1
                        border.color: lanMouse.containsMouse ? Theme.accent : "#14ffffff"
                        Behavior on color { ColorAnimation { duration: 110 } }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10

                            Text {
                                text: "󰍹"
                                font.family: Theme.fontFamily
                                font.pixelSize: 17
                                color: Theme.tertiary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: "Genel 2. Ekran (LAN)"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: "#ffffff"
                                }
                                Text {
                                    text: "1920x1080@60 · ADB gerektirmez"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.textDim
                                }
                            }
                        }

                        MouseArea {
                            id: lanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.launchDevice({ serial: "", landscapeMode: "1920x1080@60" })
                        }
                    }

                    Text {
                        visible: !root.loading && root.devices.length === 0
                        Layout.fillWidth: true
                        text: root.mode === "mirror"
                            ? "Bağlı ADB cihazı bulunamadı (USB veya Kablosuz Hata Ayıklama açık olmalı)"
                            : "ADB cihazı bulunamadı — Genel LAN (192.168.1.x:5900) ile başlatabilirsin"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textDim
                        wrapMode: Text.Wrap
                    }

                    Text {
                        visible: root.mode === "mirror"
                        Layout.fillWidth: true
                        text: "Kısayol: ALT+R cihazı döndür · ALT+←/→ pencereyi döndür · ALT+Shift+O ekran aç"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.textDim
                    }
                }
            }
        }
    }
}

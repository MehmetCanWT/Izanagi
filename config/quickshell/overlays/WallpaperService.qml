import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
    property var wallpapers: []
    property var aspectMap: ({})
    property var portraitMap: ({})
    property string activeWallpaper: ""
    property var swatches: []
    property int seedIdx: 0

    signal scanned()

    function clear() {
        wallpapers = []
        aspectMap = ({})
        portraitMap = ({})
        swatches = []
    }

    function scan() {
        svc.seedIdx = 0
        scanProc.running = true
    }

    function fetchSwatches(path) {
        if (!path) return
        swatchDebounce.targetPath = path
        swatchDebounce.restart()
    }

    function apply(path) {
        if (!path) return
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/apply-wallpaper",
            path,
            "--seed", String(svc.seedIdx)
        ])
    }

    Timer {
        id: swatchDebounce
        property string targetPath: ""
        interval: 90
        repeat: false
        onTriggered: {
            if (!targetPath) return
            swatchProc.command = [Quickshell.env("HOME") + "/.local/bin/wp-colors", targetPath]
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
                        svc.swatches = arr
                        if (svc.seedIdx >= arr.length) svc.seedIdx = 0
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
            "case \"$cur\" in \"~/\"*) cur=\"$HOME/${cur#~/}\" ;; esac; " +
            "[ -n \"$cur\" ] && [ -e \"$cur\" ] && cur=$(readlink -f \"$cur\" 2>/dev/null || printf '%s' \"$cur\"); " +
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
                        svc.activeWallpaper = line.slice(7).trim()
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
                const baseOf = (p) => {
                    const idx = p.lastIndexOf("/")
                    return idx >= 0 ? p.slice(idx + 1) : p
                }
                const activeBase = svc.activeWallpaper ? baseOf(svc.activeWallpaper) : ""
                let activeIdx = -1
                if (svc.activeWallpaper) {
                    activeIdx = list.findIndex(p => p === svc.activeWallpaper || (activeBase.length > 0 && baseOf(p) === activeBase))
                }
                let activeItem = null
                if (activeIdx >= 0) activeItem = list.splice(activeIdx, 1)[0]
                for (let i = list.length - 1; i > 0; i--) {
                    const j = Math.floor(Math.random() * (i + 1))
                    const tmp = list[i]; list[i] = list[j]; list[j] = tmp
                }
                if (activeItem !== null) list.unshift(activeItem)
                svc.aspectMap = amap
                svc.portraitMap = pmap
                svc.wallpapers = list
                svc.scanned()
            }
        }
    }
}

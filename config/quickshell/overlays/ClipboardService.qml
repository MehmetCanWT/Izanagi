import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: svc
    property string query: ""
    property var allItems: []
    property var filteredItems: []
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/cliphist-thumbs"

    signal refreshed()

    function clear() {
        query = ""
        allItems = []
        filteredItems = []
    }

    function refresh() {
        listProc.running = true
    }

    function applyFilter() {
        const q = query.trim().toLowerCase()
        filteredItems = q === ""
            ? allItems
            : allItems.filter(it => it.preview.toLowerCase().includes(q))
    }

    function copyItem(id) {
        if (!id) return
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", String(id)])
    }

    function wipeAll() {
        Quickshell.execDetached(["sh", "-c", "cliphist wipe && rm -rf \"$HOME/.cache/cliphist-thumbs\"/*"])
        allItems = []
        filteredItems = []
    }

    Process {
        id: listProc
        command: [
            "sh", "-c",
            "td=\"${XDG_CACHE_HOME:-$HOME/.cache}/cliphist-thumbs\"; " +
            "mkdir -p \"$td\"; " +
            "find \"$td\" -type f -mtime +7 -delete 2>/dev/null || true; " +
            "cliphist list 2>/dev/null | head -n 80 | while IFS=$(printf '\\t') read -r id txt; do " +
            "  case \"$txt\" in " +
            "    '[[ binary data '*) " +
            "      th=\"$td/${id}.img\"; " +
            "      [ -s \"$th\" ] || cliphist decode \"$id\" > \"$th\" 2>/dev/null || true; " +
            "      printf '%s\\t1\\t%s\\n' \"$id\" \"$txt\" ;; " +
            "    *) " +
            "      printf '%s\\t0\\t%s\\n' \"$id\" \"$txt\" ;; " +
            "  esac; " +
            "done"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                const items = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line.trim()) continue
                    const parts = line.split("\t")
                    if (parts.length < 3) continue
                    const id = parts[0]
                    const isImage = parts[1] === "1"
                    const raw = parts.slice(2).join("\t").trim()
                    const preview = isImage
                        ? raw.replace(/^\[\[\s*binary data\s*/, "Image (").replace(/\s*\]\]$/, ")")
                        : raw
                    items.push({
                        id,
                        isImage,
                        thumbPath: isImage ? (svc.thumbDir + "/" + id + ".img") : "",
                        preview
                    })
                }
                svc.allItems = items
                svc.applyFilter()
                svc.refreshed()
            }
        }
    }

    Process { id: actionProc }
}

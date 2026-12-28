import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Scope {
    id: svc
    property bool open: false
    property string query: ""
    property string mode: "all" // all | internet | dev | media | games | system | actions | calc | windows | colors
    property var windowsList: []

    readonly property var categoryDefs: [
        { id: "all",      label: "All",      icon: "󰀻", kind: "cat",  prefix: "" },
        { id: "internet", label: "Web",      icon: "󰖟", kind: "cat",  prefix: "" },
        { id: "dev",      label: "Dev",      icon: "󰅩", kind: "cat",  prefix: "" },
        { id: "media",    label: "Media",    icon: "󰎆", kind: "cat",  prefix: "" },
        { id: "games",    label: "Games",    icon: "󰊴", kind: "cat",  prefix: "" },
        { id: "system",   label: "System",   icon: "󰒓", kind: "cat",  prefix: "" },
        { id: "actions",  label: "Actions",  icon: "󱐋", kind: "tool", prefix: ">" },
        { id: "calc",     label: "Calc",     icon: "󰃬", kind: "tool", prefix: "=" },
        { id: "windows",  label: "Windows",  icon: "󰖯", kind: "tool", prefix: "@" },
        { id: "colors",   label: "Colors",   icon: "󰏘", kind: "tool", prefix: "#" }
    ]

    readonly property string effectiveMode: {
        const t = query.trim()
        if (t.startsWith(">")) return "actions"
        if (t.startsWith("=")) return "calc"
        if (t.startsWith("@")) return "windows"
        if (t.startsWith("#")) return "colors"
        return mode
    }

    readonly property bool isGridMode: {
        const m = effectiveMode
        return m !== "actions" && m !== "calc" && m !== "windows" && m !== "colors"
    }

    readonly property string cleanQuery: {
        const t = query.trim()
        if (t.startsWith(">") || t.startsWith("=") || t.startsWith("@") || t.startsWith("#")) {
            return t.slice(1).trim().toLowerCase()
        }
        return t.toLowerCase()
    }

    readonly property string calcResult: {
        if (effectiveMode !== "calc") return ""
        const expr = cleanQuery
        if (!expr || !/^[0-9+\-*/().%\s^eE]+$/.test(expr)) return ""
        try {
            const val = Function('"use strict"; return (' + expr.replace(/\^/g, "**") + ')')()
            if (typeof val === "number" && Number.isFinite(val)) return String(Math.round(val * 1e10) / 1e10)
        } catch (e) {}
        return ""
    }

    readonly property var quickActions: [
        { id: "gamemode",      name: "Toggle Game Mode",  hint: "SUPER+ALT+G", icon: "󰓅" },
        { id: "pickcolor",     name: "Pick Screen Color", hint: "hyprpicker",  icon: "󰈊" },
        { id: "wallpaper",     name: "Wallpaper Picker",  hint: "SUPER+W",     icon: "󰸉" },
        { id: "palette",       name: "Palette Settings",  hint: "Matugen",     icon: "󰏘" },
        { id: "controlcenter", name: "Control Center",    hint: "SUPER+I",     icon: "󰋜" },
        { id: "keybinds",      name: "Keybinds Sheet",    hint: "SUPER+K",     icon: "󰌌" },
        { id: "reload",        name: "Reload Quickshell", hint: "restart",     icon: "󰑓" },
        { id: "lock",          name: "Lock Screen",       hint: "SUPER+L",     icon: "󰌾" }
    ]

    readonly property var colorTokens: [
        { name: "primary",    hex: String(Theme.primary) },
        { name: "secondary",  hex: String(Theme.secondary) },
        { name: "tertiary",   hex: String(Theme.tertiary) },
        { name: "background", hex: String(Theme.background) },
        { name: "surface",    hex: String(Theme.surfaceContainer) },
        { name: "fg",         hex: String(Theme.fg) }
    ]

    property var cachedApps: []
    readonly property alias model: itemsModel

    function rebuildAppCache() {
        const apps = [...DesktopEntries.applications.values]
        const seenNames = ({})
        const out = []
        for (let i = 0; i < apps.length; i++) {
            const a = apps[i]
            if (svc.isHiddenEntry(a)) continue
            const name = String(a.name || "").trim()
            if (!name) continue
            const key = name.toLowerCase()
            if (seenNames[key]) continue
            seenNames[key] = true
            const cats = (a.categories || []).map(c => String(c).toLowerCase())
            out.push({
                kind: "app",
                appId: String(a.id || ""),
                name: name,
                nameLow: key,
                searchBlob: (key + " " + String(a.genericName || "") + " " + String(a.comment || "") + " " + String(a.id || "")).toLowerCase(),
                cats: cats,
                iconPath: a.icon ? Quickshell.iconPath(a.icon, true) : ""
            })
        }
        out.sort((x, y) => x.name.localeCompare(y.name))
        svc.cachedApps = out
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { appCacheTimer.restart() }
    }

    Timer {
        id: appCacheTimer
        interval: 80
        repeat: false
        onTriggered: svc.rebuildAppCache()
    }

    Component.onCompleted: appCacheTimer.restart()

    function refreshWindows() {
        if (!winProc.running) winProc.running = true
    }

    function reset() {
        query = ""
        mode = "all"
    }

    function appMatchesCategory(entry, catId) {
        if (catId === "all") return true
        const cats = entry.cats || (entry.categories || []).map(c => String(c).toLowerCase())
        const has = (...names) => names.some(n => cats.some(c => c.indexOf(n) !== -1))
        if (catId === "internet") return has("network", "webbrowser", "chat", "instantmessaging", "email", "filetransfer", "remoteaccess")
        if (catId === "dev") return has("development", "ide", "texteditor", "terminalemulator", "building", "consoleonly")
        if (catId === "media") return has("audiovideo", "audio", "video", "music", "player", "mixer", "graphics", "photography", "2dgraphics", "3dgraphics", "rastergraphics", "tv")
        if (catId === "games") return has("game", "actiongame", "adventuregame", "simulation", "emulator")
        if (catId === "system") return has("system", "settings", "hardwaresettings", "monitor", "packagemanager", "filemanager", "filetools", "utility", "office")
        return true
    }

    function isHiddenEntry(entry) {
        if (!entry) return true
        if (entry.noDisplay) return true
        const idLow = String(entry.id || "").toLowerCase()
        const nameLow = String(entry.name || "").toLowerCase()
        if (idLow === "emu-medium" || idLow.indexOf("android-emulator") !== -1) return true
        if (nameLow.indexOf("android emulator") !== -1) return true
        return false
    }

    function launchDesktopEntry(appId) {
        const apps = [...DesktopEntries.applications.values]
        const entry = DesktopEntries.byId(appId) || apps.find(a => a && String(a.id || "") === appId)
        if (!entry) {
            console.warn("Launcher: desktop entry not found for", appId)
            return false
        }
        const cmd = entry.command ? [...entry.command].filter(x => x !== undefined && x !== null && String(x).length > 0).map(x => String(x)) : []
        if (cmd.length > 0) {
            if (entry.runInTerminal) {
                Quickshell.execDetached(["env", "-u", "ELECTRON_RUN_AS_NODE", "ghostty", "-e", ...cmd])
            } else if (entry.workingDirectory && String(entry.workingDirectory).length > 0) {
                Quickshell.execDetached(["env", "-u", "ELECTRON_RUN_AS_NODE", "sh", "-c", 'cd "$1" && shift && exec "$@"', "_", String(entry.workingDirectory), ...cmd])
            } else {
                Quickshell.execDetached(["env", "-u", "ELECTRON_RUN_AS_NODE", ...cmd])
            }
            return true
        }
        if (typeof entry.execute === "function") {
            entry.execute()
            return true
        }
        return false
    }

    function runActionById(id) {
        if (id === "gamemode") Quickshell.execDetached(["hyprctl", "eval", "IZ_GAMEMODE.toggle()"])
        else if (id === "pickcolor") Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/pick-color"])
        else if (id === "wallpaper") Quickshell.execDetached(["qs", "ipc", "call", "wallpaper", "toggle"])
        else if (id === "palette") Quickshell.execDetached(["qs", "ipc", "call", "controlcenter", "openTab", "palette"])
        else if (id === "controlcenter") Quickshell.execDetached(["qs", "ipc", "call", "controlcenter", "openTab", "home"])
        else if (id === "keybinds") Quickshell.execDetached(["qs", "ipc", "call", "keybinds", "toggle"])
        else if (id === "reload") Quickshell.execDetached(["sh", "-c", "setsid -f sh -c 'sleep 0.25; if [ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ] && grep -qsE \"0x8086|0x1002\" /sys/class/drm/card[0-9]/device/vendor; then export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json; fi; exec env -u ELECTRON_RUN_AS_NODE -u T3_ACP_MCP_NODE quickshell >/tmp/qs_restart.log 2>&1 </dev/null' >/dev/null 2>&1; pkill -x quickshell"])
        else if (id === "lock") Quickshell.execDetached(["sh", "-c", "pidof hyprlock || hyprlock"])
    }

    function activate(item) {
        if (!item) return
        const kind = String(item.kind || "")
        const appId = String(item.appId || "")
        const actionId = String(item.actionId || "")
        const value = String(item.value || "")
        const addr = String(item.addr || "")

        if (kind === "app") {
            svc.launchDesktopEntry(appId)
        } else if (kind === "action") {
            svc.runActionById(actionId)
        } else if (kind === "calc" || kind === "color") {
            if (value) Quickshell.execDetached(["wl-copy", value])
        } else if (kind === "window" && addr) {
            const hex = addr.startsWith("0x") ? addr : ("0x" + addr)
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ window = "address:' + hex + '" })'])
        }
        svc.open = false
    }

    Process {
        id: winProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text)
                    svc.windowsList = Array.isArray(arr) ? arr.filter(w => w && w.mapped) : []
                } catch (e) { svc.windowsList = [] }
            }
        }
    }

    ScriptModel {
        id: itemsModel
        values: {
            if (!svc.open) return []
            const m = svc.effectiveMode
            const q = svc.cleanQuery
            if (m === "calc") {
                if (svc.calcResult.length === 0) return []
                return [{ kind: "calc", name: q + " = " + svc.calcResult, hint: "Copy", value: svc.calcResult, glyph: "󰃬" }]
            }
            if (m === "actions") {
                return svc.quickActions.filter(a => !q || a.name.toLowerCase().includes(q) || a.hint.toLowerCase().includes(q))
                    .map(a => ({ kind: "action", actionId: a.id, name: a.name, hint: a.hint, glyph: a.icon }))
            }
            if (m === "windows") {
                return svc.windowsList.filter(w => !q || (w.title || "").toLowerCase().includes(q) || (w.class || "").toLowerCase().includes(q))
                    .map(w => ({ kind: "window", name: w.title || w.class || "", hint: "WS " + (w.workspace ? w.workspace.id : "?"), addr: w.address || "", cls: w.class || "" }))
            }
            if (m === "colors") {
                return svc.colorTokens.filter(c => !q || c.name.includes(q) || c.hex.toLowerCase().includes(q))
                    .map(c => ({ kind: "color", name: c.hex.toUpperCase(), hint: c.name, value: c.hex }))
            }

            if (svc.cachedApps.length === 0) svc.rebuildAppCache()
            const list = svc.cachedApps
            const filtered = []
            for (let i = 0; i < list.length; i++) {
                const a = list[i]
                if (q) {
                    if (a.searchBlob.indexOf(q) === -1) continue
                } else if (!svc.appMatchesCategory(a, m)) {
                    continue
                }
                filtered.push(a)
            }
            return filtered
        }
    }
}

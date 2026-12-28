import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Scope {
    id: model
    property int wsRev: 0

    // Pinned quick-launch favorites (focused if running, launched otherwise)
    readonly property var pinnedDefs: [
        { cls: "com.mitchellh.ghostty", match: "ghostty", label: "Ghostty", cmd: ["ghostty"] },
        { cls: "helium-browser", match: "helium", label: "Helium Browser", cmd: ["helium-browser"] },
        { cls: "dev.noctalia.luciole", match: "luciole", label: "Luciole", cmd: ["luciole"] }
    ]

    readonly property var allToplevels: {
        const _r = model.wsRev
        return [...Hyprland.toplevels.values]
    }

    readonly property var pinnedItems: {
        const list = model.allToplevels
        return model.pinnedDefs.map(def => {
            const found = list.find(t => {
                if (!t) return false
                const c = ((t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || "").toLowerCase()
                return c.indexOf(def.match) !== -1
            })
            const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
            const addr = found && found.address ? String(found.address) : ""
            return {
                label: def.label,
                icon: Theme.appIcon(def.cls),
                cmd: def.cmd,
                running: !!found,
                address: addr,
                active: addr.length > 0 && addr === activeAddr
            }
        })
    }

    readonly property var windows: {
        const fw = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
        if (fw <= 0) return []
        const activeAddr = Hyprland.activeToplevel && Hyprland.activeToplevel.address ? String(Hyprland.activeToplevel.address) : ""
        const out = []
        const list = model.allToplevels
        for (let i = 0; i < list.length; i++) {
            const t = list[i]; if (!t) continue
            const tws = t.workspace ? t.workspace.id : (t.lastIpcObject && t.lastIpcObject.workspace ? t.lastIpcObject.workspace.id : -1)
            if (tws !== fw) continue
            const addr = t.address ? String(t.address) : ""
            const cls = (t.wayland && t.wayland.appId)
                ? String(t.wayland.appId)
                : ((t.lastIpcObject && (t.lastIpcObject.class || t.lastIpcObject.initialClass))
                    ? String(t.lastIpcObject.class || t.lastIpcObject.initialClass) : "")
            const title = t.title || (t.lastIpcObject && t.lastIpcObject.title) || cls || "Window"
            out.push({
                address: addr,
                label: title,
                icon: Theme.appIcon(cls),
                running: true,
                active: activeAddr.length > 0 && addr === activeAddr
            })
        }
        return out
    }

    function focusOrClose(addr, close) {
        if (!addr) return
        const hex = addr.startsWith("0x") ? addr : ("0x" + addr)
        Hyprland.dispatch(close
            ? `hl.dsp.window.close({ window = "address:${hex}" })`
            : `hl.dsp.focus({ window = "address:${hex}" })`)
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            const n = ev.name
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" || n === "activewindowv2" || n === "workspace" || n === "workspacev2") {
                Hyprland.refreshToplevels()
                model.wsRev++
            }
        }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() { model.wsRev++ }
    }
}

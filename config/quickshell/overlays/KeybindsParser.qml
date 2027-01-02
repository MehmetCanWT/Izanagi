import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: parser
    property var groupedCols: []

    function clear() { groupedCols = [] }
    function reload() { bindsFile.reload() }

    function humanDesc(act) {
        if (act === "launcher") return "Open App Launcher"
        if (act === "terminal") return "Open Ghostty Terminal"
        if (act === "fileManager") return "Open Luciole (tiled)"
        if (act === "browser") return "Open Helium Browser"
        if (act.includes("wallpaper toggle")) return "Open Wallpaper Picker"
        if (act.includes("clipboard toggle")) return "Open Clipboard History"
        if (act.includes("keybinds toggle")) return "Show Keybinds Sheet"
        if (act.includes("controlcenter toggle home")) return "Control Center"
        if (act.includes("controlcenter toggle notifications")) return "Notifications Panel"
        if (act.includes("controlcenter toggle power")) return "Power / Log Out Menu"
        if (act.includes("lock lock") || act.includes("hyprlock")) return "Lock Screen"
        if (act.includes("switcher next")) return "Next Window"
        if (act.includes("switcher prev")) return "Previous Window"
        if (act.includes("overview.toggle()")) return "Overview (workspace)"
        if (act.includes("overview.toggle(all)")) return "Overview (all)"
        if (act.includes("window.close")) return "Close Window"
        if (act.includes("window.float")) return "Toggle Floating"
        if (act.includes("fullscreen(0)")) return "True Fullscreen"
        if (act.includes("window.pseudo")) return "Toggle Pseudo"
        if (act.includes("togglesplit")) return "Toggle Split"
        if (act.includes("show-desktop.sh")) return "Show Desktop"
        if (act.includes("toggle_special")) return "Toggle Scratchpad"
        if (act.includes("special:magic")) return "Move to Scratchpad"
        if (act.includes("direction = left") && act.includes("focus")) return "Focus Left"
        if (act.includes("direction = right") && act.includes("focus")) return "Focus Right"
        if (act.includes("direction = up") && act.includes("focus")) return "Focus Up"
        if (act.includes("direction = down") && act.includes("focus")) return "Focus Down"
        if (act.includes("direction = left") && act.includes("swap")) return "Swap Left"
        if (act.includes("direction = right") && act.includes("swap")) return "Swap Right"
        if (act.includes("direction = up") && act.includes("swap")) return "Swap Up"
        if (act.includes("direction = down") && act.includes("swap")) return "Swap Down"
        if (act.includes("e+1")) return "Next Workspace"
        if (act.includes("e-1")) return "Previous Workspace"
        if (act.includes("screenshot.sh region")) return "Screenshot Region"
        if (act.includes("screenshot.sh full")) return "Screenshot Fullscreen"
        if (act.includes("pick-color")) return "Pick Screen Color"
        if (act.includes("AUDIO_SINK") && act.includes("5%+")) return "Volume +5%"
        if (act.includes("AUDIO_SINK") && act.includes("5%-")) return "Volume -5%"
        if (act.includes("AUDIO_SINK") && act.includes("toggle")) return "Mute Speaker"
        if (act.includes("AUDIO_SOURCE")) return "Mute Microphone"
        if (act.includes("brightnessctl") && act.includes("+5%")) return "Brightness +5%"
        if (act.includes("brightnessctl") && act.includes("5%-")) return "Brightness -5%"
        if (act.includes("playerctl") && act.includes("next")) return "Next Track"
        if (act.includes("playerctl") && act.includes("prev")) return "Previous Track"
        if (act.includes("playerctl") && act.includes("play-pause")) return "Play / Pause"
        return act
    }

    function catFor(keys, desc) {
        if (/^(XF86|Print|SHIFT \+ Print|ALT \+ Print)/.test(keys) || /workspace|Track|Volume|Brightness|Mute|Screenshot|Pick Screen Color|Record|Play/i.test(desc)) return 3
        if (/^(Focus|Swap)/.test(desc)) return 2
        if (/Window|Floating|Fullscreen|Pseudo|Split|Desktop|Scratchpad|Overview|Mouse|Drag|Game Mode/.test(desc)) return 1
        return 0
    }

    function parseLua(src) {
        const seenKeys = ({})
        const items = [
            { keys: "SUPER + 1..0", desc: "Switch to workspace 1-10", cat: 3 },
            { keys: "SUPER + SHIFT + 1..0", desc: "Move to workspace 1-10", cat: 3 },
            { keys: "SUPER + Drag", desc: "Move / Resize window", cat: 1 },
            { keys: "SUPER + F", desc: "Smart Fullscreen", cat: 1 },
            { keys: "SUPER + ALT + G", desc: "Toggle Game Mode", cat: 1 }
        ]
        for (const it of items) seenKeys[it.keys] = true
        for (const rawLine of src.split("\n")) {
            const line = rawLine.trim()
            if (!line.startsWith("hl.bind(")) continue
            const m = line.match(/^hl\.bind\(([^,]+),\s*(.+)\)$/)
            if (!m) continue
            const rawKey = m[1].trim()
                .replace(/mainMod\s*\.\.\s*"/g, '"SUPER')
                .replace(/"/g, "")
                .replace(/\s+/g, " ")
            if (rawKey.includes("mouse:272") || rawKey.includes("mouse:273") || rawKey.includes(".. key")) continue
            const rawAct = m[2].trim()
                .replace(/,\s*\{[^}]*\}\s*$/, "")
                .replace(/^hl\.dsp\.exec_cmd\((.*)\)$/, "$1")
                .replace(/^hl\.dsp\./, "")
                .replace(/["']/g, "")
            if (rawAct.startsWith("function")) continue
            if (seenKeys[rawKey]) continue
            seenKeys[rawKey] = true
            const desc = parser.humanDesc(rawAct)
            items.push({ keys: rawKey, desc: desc, cat: parser.catFor(rawKey, desc) })
        }

        const names = ["Apps & Shell", "Windows & Layout", "Focus & Swap", "Workspaces, Media & Capture"]
        const buckets = [[], [], [], []]
        for (const b of items) buckets[b.cat || 0].push(b)
        parser.groupedCols = names.map((title, idx) => ({ title: title, items: buckets[idx] })).filter(c => c.items.length > 0)
    }

    FileView {
        id: bindsFile
        path: Quickshell.env("HOME") + "/.config/hypr/configs/keybinds.lua"
        onLoaded: parser.parseLua(text())
    }
}

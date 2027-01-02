import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../.."

Scope {
    id: svc
    required property bool active

    property string selectedProfile: "stable"
    property bool traceEnabled: false
    property bool gameModeOn: false
    property var live: ({ gpu: { state: "unavailable" } })
    property var report: ({ available: false })

    readonly property string profileBin: Quickshell.env("HOME") + "/.local/bin/izanagi-game-profile"
    readonly property string reportBin: Quickshell.env("HOME") + "/.local/bin/izanagi-game-report"
    readonly property var activeWindow: Hyprland.activeToplevel
    readonly property string activeClass: {
        const w = svc.activeWindow
        const ipc = w && w.lastIpcObject ? w.lastIpcObject : null
        const wayland = w && w.wayland ? w.wayland : null
        return String((ipc && (ipc.class || ipc.initialClass)) || (wayland && wayland.appId) || "")
    }
    readonly property bool activeIsGame: {
        const w = svc.activeWindow
        const ipc = w && w.lastIpcObject ? w.lastIpcObject : null
        const kind = String((ipc && (ipc.content_type || ipc.contentType)) || "").toLowerCase()
        const cls = svc.activeClass.toLowerCase()
        return kind === "game" || kind === "3" || /steam_app_|gamescope|lutris|heroic|minecraft|prismlauncher|(^|\.)cs2$|dota2|factorio/.test(cls)
    }
    readonly property string activeTitle: svc.activeWindow ? String(svc.activeWindow.title || "") : ""
    readonly property string gpuState: (svc.live.gpu && svc.live.gpu.state) ? String(svc.live.gpu.state) : "unavailable"
    readonly property real vramPct: {
        const used = Number(svc.live.gpu && svc.live.gpu.vram_used)
        const total = Number(svc.live.gpu && svc.live.gpu.vram_total)
        return (total > 0 && !isNaN(used)) ? Math.min(100, Math.round(used * 100 / total)) : -1
    }
    readonly property string vramLabel: {
        if (svc.gpuState === "suspended") return "VRAM Sleep"
        const used = Number(svc.live.gpu && svc.live.gpu.vram_used)
        const total = Number(svc.live.gpu && svc.live.gpu.vram_total)
        if (total > 0 && !isNaN(used)) {
            return "VRAM " + (used / 1024).toFixed(1) + "/" + (total / 1024).toFixed(1) + " GB"
        }
        return "VRAM —"
    }
    readonly property string headroomText: {
        const gpu = svc.live.gpu || {}
        if (svc.gpuState === "suspended") return "dGPU sleeping · Ready to launch"
        if (gpu.temp === null && gpu.load === null && (svc.live.cpu_temp === null || svc.live.cpu_temp === undefined)) return "Telemetry unavailable"
        if (svc.vramPct >= 92) return "VRAM headroom low"
        if (gpu.temp !== null && Number(gpu.temp) >= 85) return "GPU temperature high"
        if (svc.live.cpu_temp !== null && Number(svc.live.cpu_temp) >= 95) return "CPU temperature high"
        if (gpu.load !== null && Number(gpu.load) >= 97) return "GPU fully loaded"
        return "Thermal & VRAM headroom OK"
    }
    readonly property bool headroomWarn: {
        const gpu = svc.live.gpu || {}
        return svc.vramPct >= 92
            || (gpu.temp !== null && Number(gpu.temp) >= 85)
            || (svc.live.cpu_temp !== null && Number(svc.live.cpu_temp) >= 95)
    }

    function refresh() {
        if (!liveProc.running) liveProc.running = true
        if (!latestProc.running) latestProc.running = true
        if (!profileProc.running) {
            profileProc.command = svc.activeIsGame && svc.activeClass
                ? [svc.profileBin, "get", svc.activeClass]
                : [svc.profileBin, "get"]
            profileProc.running = true
        }
        if (!traceProc.running) {
            traceProc.command = [svc.profileBin, "trace", "status"]
            traceProc.running = true
        }
    }

    function setProfile(name) {
        if (profileProc.running) return
        svc.selectedProfile = name
        profileProc.command = (svc.activeIsGame && svc.activeClass)
            ? [svc.profileBin, "set", svc.activeClass, name]
            : [svc.profileBin, "current", name]
        profileProc.running = true
    }

    function toggleGameMode() {
        Quickshell.execDetached(["hyprctl", "eval", "IZ_GAMEMODE.toggle()"])
    }

    function toggleTrace() {
        if (traceProc.running) return
        const enabled = !svc.traceEnabled
        svc.traceEnabled = enabled
        traceProc.command = [svc.profileBin, "trace", enabled ? "on" : "off"]
        traceProc.running = true
    }

    FileView {
        path: Theme.runtimeDir + "/izanagi-gamemode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: svc.gameModeOn = text().trim() === "1"
        onLoadFailed: svc.gameModeOn = false
    }

    FileView {
        path: Theme.runtimeDir + "/izanagi-game-profile"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const value = text().trim()
            if (["stable", "adaptive", "latency", "hdr"].indexOf(value) >= 0) svc.selectedProfile = value
        }
    }

    Process {
        id: liveProc
        command: [svc.reportBin, "live"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { svc.live = JSON.parse(this.text) } catch (_) { svc.live = ({ gpu: { state: "unavailable" } }) }
            }
        }
    }

    Process {
        id: latestProc
        command: [svc.reportBin, "latest"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { svc.report = JSON.parse(this.text) } catch (_) { svc.report = ({ available: false }) }
            }
        }
    }

    Process {
        id: profileProc
        stdout: StdioCollector {
            onStreamFinished: {
                const value = this.text.trim()
                if (["stable", "adaptive", "latency", "hdr"].indexOf(value) >= 0) svc.selectedProfile = value
            }
        }
    }

    Process {
        id: traceProc
        stdout: StdioCollector {
            onStreamFinished: {
                const v = this.text.trim()
                if (v === "on" || v === "off") svc.traceEnabled = v === "on"
            }
        }
    }

    Timer {
        interval: 2500
        running: svc.active
        repeat: true
        triggeredOnStart: true
        onTriggered: svc.refresh()
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { if (svc.active) svc.refresh() }
    }

    Connections {
        target: svc.activeWindow
        function onTitleChanged() { if (svc.active) svc.refresh() }
    }
}

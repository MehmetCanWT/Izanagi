pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme

    readonly property string fontFamily: "0xProto Nerd Font"
    readonly property int fontSize: 13
    readonly property int barHeight: 34
    readonly property int barMarginTop: 4
    readonly property int barMarginSide: 8
    readonly property int barRadius: 10

    // Live Material You 3 palette loaded from colors.json
    property var palette: ({})

    property FileView colorsFile: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/colors.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                theme.palette = JSON.parse(text())
            } catch (e) {
                // Keep fallback palette on transient partial write
            }
        }
    }

    function c(key, fallback) {
        return (palette && palette[key]) ? palette[key] : fallback
    }

    function appIcon(cls) {
        const raw = String(cls || "").trim()
        if (!raw) return ""
        const low = raw.toLowerCase()
        const cands = [raw, low]
        const e = DesktopEntries.heuristicLookup(raw) || DesktopEntries.heuristicLookup(low)
        if (e && e.icon) cands.unshift(e.icon)
        // Strip common app suffixes/prefixes (e.g. antigravity-app -> antigravity)
        const stripped = low.replace(/-(app|bin|nightly|desktop|wayland)$/, "")
        if (stripped !== low) cands.push(stripped)
        if (low.indexOf(".") !== -1) cands.push(low.split(".").pop())
        for (let i = 0; i < cands.length; i++) {
            const p = Quickshell.iconPath(cands[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    // Full Material You 3 tokens
    readonly property color sourceColor: c("source_color", "#89b4fa")
    readonly property color primary: c("primary", "#89b4fa")
    readonly property color fgOnPrimary: c("on_primary", "#11111b")
    readonly property color primaryContainer: c("primary_container", "#313244")
    readonly property color fgOnPrimaryContainer: c("on_primary_container", "#cdd6f4")
    readonly property color secondary: c("secondary", "#b4befe")
    readonly property color fgOnSecondary: c("on_secondary", "#11111b")
    readonly property color secondaryContainer: c("secondary_container", "#313244")
    readonly property color tertiary: c("tertiary", "#cba6f7")
    readonly property color fgOnTertiary: c("on_tertiary", "#11111b")
    readonly property color tertiaryContainer: c("tertiary_container", "#45475a")

    readonly property color background: c("background", "#11111b")
    readonly property color surface: c("surface", "#181825")
    readonly property color surfaceDim: c("surface_dim", "#11111b")
    readonly property color surfaceBright: c("surface_bright", "#313244")
    readonly property color surfaceContainerLowest: c("surface_container_lowest", "#0b0b12")
    readonly property color surfaceContainerLow: c("surface_container_low", "#181825")
    readonly property color surfaceContainer: c("surface_container", "#1e1e2e")
    readonly property color surfaceContainerHigh: c("surface_container_high", "#2a2a3c")
    readonly property color surfaceContainerHighest: c("surface_container_highest", "#313244")

    readonly property color fg: c("on_surface", "#cdd6f4")
    readonly property color fgDim: c("on_surface_variant", "#a6adc8")
    readonly property color outline: c("outline", "#6c7086")
    readonly property color outlineVariant: c("outline_variant", "#45475a")
    readonly property color error: c("error", "#f38ba8")

    // Semantic aliases used across Bar & WallpaperPicker
    readonly property color barBackground: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, 0.78)
    readonly property color barBorder: Qt.rgba(primary.r, primary.g, primary.b, 0.48)
    readonly property color capsuleBg: Qt.rgba(surface.r, surface.g, surface.b, 0.52)
    // Liquid Glass optical tokens (derived from active Matugen palette)
    readonly property color glassBg: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, 0.74)
    readonly property color glassElevated: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, 0.82)
    readonly property color glassRim: Qt.rgba(1, 1, 1, 0.22)
    readonly property color glassRimAccent: Qt.rgba(primary.r, primary.g, primary.b, 0.52)
    readonly property color glassSheenTop: Qt.rgba(1, 1, 1, 0.14)
    readonly property color glassSheenBot: Qt.rgba(primary.r, primary.g, primary.b, 0.08)
    readonly property color glassPrimaryHi: Qt.lighter(primary, 1.12)
    readonly property color gameAccent: "#6ee7b7"
    readonly property var m3Spring: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
    // Layered glass Control Center tokens (derived from active palette)
    readonly property color ccPanelBg: Qt.rgba(surfaceContainer.r * 0.92, surfaceContainer.g * 0.92, surfaceContainer.b * 0.92, 0.88)
    readonly property color ccPanelBorder: Qt.rgba(1, 1, 1, 0.20)
    readonly property color ccRailBg: Qt.rgba(surface.r, surface.g, surface.b, 0.50)
    readonly property color ccCardBg: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, 0.72)
    readonly property color ccCardHoverBg: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, 0.90)
    readonly property color ccCardBorder: Qt.rgba(fg.r, fg.g, fg.b, 0.22)
    readonly property color ccActiveBorder: Qt.rgba(1, 1, 1, 0.30)
    readonly property color ccPrimaryTop: Qt.lighter(primary, 1.07)
    readonly property color bg: Qt.rgba(surfaceContainerLowest.r, surfaceContainerLowest.g, surfaceContainerLowest.b, 0.88)
    readonly property color panelBackground: Qt.rgba(surfaceContainerLowest.r, surfaceContainerLowest.g, surfaceContainerLowest.b, 0.97)
    readonly property color panelHover: Qt.rgba(primary.r, primary.g, primary.b, 0.18)
    readonly property color panelAccent: c("panel_accent", "#f0b782")
    readonly property color panelBorder: Qt.rgba(panelAccent.r, panelAccent.g, panelAccent.b, 0.32)
    readonly property color sliderTrack: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
    readonly property color sliderThumb: c("slider_thumb", "#fff7ed")
    readonly property color surfaceAlt: surfaceContainerHigh
    readonly property color text: fg
    readonly property color textDim: fgDim
    readonly property color accent: primary
    readonly property color accentAlt: tertiary
    readonly property color border: Qt.rgba(primary.r, primary.g, primary.b, 0.38)
}

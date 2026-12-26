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

    // Adaptive Liquid Glass optical tokens (balanced for both dark & light Matugen palettes)
    readonly property bool isDarkPalette: background.hslLightness < 0.5
    readonly property color glassBg: isDarkPalette
        ? Qt.rgba(Math.min(1, surfaceContainer.r * 1.35 + 0.06), Math.min(1, surfaceContainer.g * 1.35 + 0.06), Math.min(1, surfaceContainer.b * 1.35 + 0.08), 0.66)
        : Qt.rgba(surfaceContainer.r * 0.94, surfaceContainer.g * 0.94, surfaceContainer.b * 0.96, 0.84)
    readonly property color glassElevated: isDarkPalette
        ? Qt.rgba(Math.min(1, surfaceContainerHigh.r * 1.28 + 0.08), Math.min(1, surfaceContainerHigh.g * 1.28 + 0.08), Math.min(1, surfaceContainerHigh.b * 1.28 + 0.10), 0.76)
        : Qt.rgba(surfaceContainerHigh.r * 0.96, surfaceContainerHigh.g * 0.96, surfaceContainerHigh.b * 0.98, 0.90)
    readonly property color glassRim: isDarkPalette ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(0.06, 0.09, 0.16, 0.22)
    readonly property color glassRimAccent: isDarkPalette
        ? Qt.rgba(primary.r, primary.g, primary.b, 0.62)
        : Qt.rgba(primary.r * 0.82, primary.g * 0.82, primary.b * 0.82, 0.70)
    readonly property color glassSheenTop: isDarkPalette ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color glassSheenBot: Qt.rgba(primary.r, primary.g, primary.b, isDarkPalette ? 0.10 : 0.08)
    readonly property color glassTrackBg: isDarkPalette ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0.06, 0.09, 0.16, 0.14)
    readonly property color glassWidgetBg: isDarkPalette
        ? Qt.rgba(Math.min(1, surfaceContainer.r * 1.28 + 0.05), Math.min(1, surfaceContainer.g * 1.28 + 0.05), Math.min(1, surfaceContainer.b * 1.28 + 0.07), 0.60)
        : Qt.rgba(surfaceContainer.r * 0.95, surfaceContainer.g * 0.95, surfaceContainer.b * 0.97, 0.80)
    readonly property color glassPrimaryHi: isDarkPalette ? Qt.lighter(primary, 1.15) : Qt.darker(primary, 1.18)
    readonly property color gameAccent: isDarkPalette ? "#6ee7b7" : "#059669"
    readonly property var m3Spring: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]

    // Semantic aliases used across Bar & Control Center
    readonly property color barBackground: isDarkPalette
        ? Qt.rgba(Math.min(1, surfaceContainer.r * 1.30 + 0.05), Math.min(1, surfaceContainer.g * 1.30 + 0.05), Math.min(1, surfaceContainer.b * 1.30 + 0.07), 0.72)
        : Qt.rgba(surfaceContainer.r * 0.95, surfaceContainer.g * 0.95, surfaceContainer.b * 0.97, 0.86)
    readonly property color barBorder: glassRimAccent
    readonly property color capsuleBg: isDarkPalette ? Qt.rgba(0, 0, 0, 0.28) : Qt.rgba(0.06, 0.09, 0.16, 0.08)
    // Layered glass Control Center tokens (derived from active palette)
    readonly property color ccPanelBg: glassBg
    readonly property color ccPanelBorder: glassRim
    readonly property color ccRailBg: isDarkPalette ? Qt.rgba(0, 0, 0, 0.26) : Qt.rgba(0.06, 0.09, 0.16, 0.07)
    readonly property color ccCardBg: isDarkPalette ? Qt.rgba(surfaceContainer.r * 1.2, surfaceContainer.g * 1.2, surfaceContainer.b * 1.2, 0.56) : Qt.rgba(1, 1, 1, 0.58)
    readonly property color ccCardHoverBg: glassElevated
    readonly property color ccCardBorder: isDarkPalette ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(0.06, 0.09, 0.16, 0.16)
    readonly property color ccActiveBorder: glassRim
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

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme

    readonly property string fontFamily: "0xProto Nerd Font"
    readonly property string iconFont: "0xProto Nerd Font Mono"
    readonly property int fontSize: 13
    readonly property int fontXs: 10
    readonly property int fontSm: 11
    readonly property int fontMd: 12
    readonly property int fontLg: 14
    readonly property int fontXl: 18

    readonly property int padXs: 6
    readonly property int padSm: 10
    readonly property int padMd: 12
    readonly property int padLg: 16
    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 10
    readonly property int spaceLg: 14
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 20

    readonly property int barHeight: 34
    readonly property int barMarginTop: 4
    readonly property int barMarginSide: 8
    readonly property int barRadius: 10

    // Standard XDG directories shared across services
    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (homeDir + "/.local/state")) + "/izanagi"
    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") || (homeDir + "/.cache")

    // Live Material You 3 palette loaded from colors.json
    property var palette: ({})

    property FileView colorsFile: FileView {
        path: theme.homeDir + "/.config/quickshell/colors.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                theme.palette = JSON.parse(text())
            } catch (e) {
                // Keep previous palette on transient partial write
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
        const stripped = low.replace(/-(app|bin|nightly|desktop|wayland)$/, "")
        if (stripped !== low) cands.push(stripped)
        if (low.indexOf(".") !== -1) {
            const last = low.split(".").pop()
            cands.push(last)
            const base = last.replace(/_app$/, "")
            if (base !== last) cands.push(base)
        }
        const e = DesktopEntries.heuristicLookup(raw) || DesktopEntries.heuristicLookup(low)
        if (e && e.icon) cands.unshift(e.icon)
        else {
            const apps = [...DesktopEntries.applications.values]
            for (let i = 0; i < apps.length; i++) {
                const a = apps[i]
                if (!a || !a.icon) continue
                const id = String(a.id || "").toLowerCase()
                const sc = String(a.startupClass || "").toLowerCase()
                const nm = String(a.name || "").toLowerCase()
                if (sc === low || id === low || nm === low || id.endsWith("." + low) || id.startsWith(low + "-") || (stripped.length >= 3 && (sc.indexOf(stripped) !== -1 || id.indexOf(stripped) !== -1))) {
                    cands.unshift(a.icon)
                    break
                }
            }
        }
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
    readonly property color fgOnSecondaryContainer: c("on_secondary_container", "#cdd6f4")
    readonly property color tertiary: c("tertiary", "#cba6f7")
    readonly property color fgOnTertiary: c("on_tertiary", "#11111b")
    readonly property color tertiaryContainer: c("tertiary_container", "#45475a")
    readonly property color fgOnTertiaryContainer: c("on_tertiary_container", "#cdd6f4")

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
    readonly property color fgOnError: c("on_error", "#11111b")
    readonly property color errorContainer: c("error_container", "#93000a")
    readonly property color fgOnErrorContainer: c("on_error_container", "#ffdad6")
    readonly property color inverseSurface: c("inverse_surface", "#cdd6f4")
    readonly property color inverseOnSurface: c("inverse_on_surface", "#181825")
    readonly property color inversePrimary: c("inverse_primary", "#4c6ef5")
    readonly property color scrim: c("scrim", "#000000")

    // Adaptive Dark & Light Material You surface & overlay tokens
    readonly property bool isDarkPalette: background.hslLightness < 0.5
    readonly property color scrimBg: Qt.rgba(scrim.r, scrim.g, scrim.b, isDarkPalette ? 0.45 : 0.28)
    readonly property color shadowColor: Qt.rgba(0, 0, 0, isDarkPalette ? 0.48 : 0.20)
    readonly property color gameAccent: isDarkPalette ? "#4ade80" : "#15803d"
    readonly property color gameSurfaceBg: isDarkPalette ? Qt.rgba(0.06, 0.14, 0.10, 0.96) : Qt.rgba(0.86, 0.98, 0.91, 0.96)
    readonly property color overlayText: isDarkPalette ? "#ffffff" : fg
    readonly property color overlayTextDim: isDarkPalette ? "#e6ffffff" : fgDim
    readonly property color overlayTextOutline: isDarkPalette ? "#cc000000" : "#99ffffff"
    readonly property color subtleBorder: isDarkPalette ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.18)
    readonly property color subtleHover: isDarkPalette ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color swatchSelectedBorder: isDarkPalette ? "#ffffff" : fg

    readonly property color glassBg: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, 0.96)
    readonly property color glassElevated: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, 0.98)
    readonly property color glassRim: outlineVariant
    readonly property color glassRimAccent: primary
    readonly property color glassSheenTop: "transparent"
    readonly property color glassSheenBot: "transparent"
    readonly property color glassTrackBg: isDarkPalette ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.14)
    readonly property color glassWidgetBg: "transparent"
    readonly property color glassPrimaryHi: primary
    readonly property var m3Spring: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]

    // Semantic aliases used across Bar & Control Center
    readonly property color barBackground: surfaceContainer
    readonly property color barBorder: primary
    readonly property color capsuleBg: surfaceContainerHigh
    readonly property color ccPanelBg: surfaceContainer
    readonly property color ccPanelBorder: primary
    readonly property color ccRailBg: surfaceContainerLow
    readonly property color ccCardBg: surfaceContainerHigh
    readonly property color ccCardHoverBg: surfaceContainerHighest
    readonly property color ccCardBorder: outlineVariant
    readonly property color ccActiveBorder: primary
    readonly property color ccPrimaryTop: primary
    readonly property color bg: Qt.rgba(surfaceContainerLowest.r, surfaceContainerLowest.g, surfaceContainerLowest.b, 0.94)
    readonly property color panelBackground: surfaceContainer
    readonly property color panelHover: Qt.rgba(primary.r, primary.g, primary.b, 0.18)
    readonly property color panelAccent: primary
    readonly property color panelBorder: Qt.rgba(primary.r, primary.g, primary.b, 0.32)
    readonly property color sliderTrack: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
    readonly property color sliderThumb: isDarkPalette ? fg : surfaceContainerLowest
    readonly property color surfaceAlt: surfaceContainerHigh
    readonly property color text: fg
    readonly property color textDim: fgDim
    readonly property color accent: primary
    readonly property color accentAlt: tertiary
    readonly property color border: Qt.rgba(primary.r, primary.g, primary.b, 0.38)
}

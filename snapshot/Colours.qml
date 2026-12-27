pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Caelestia's colour names, filled with the "touch grass" theme by day and by night
Singleton {
    id: root

    property bool night: false
    readonly property bool light: false
    readonly property bool switchingTheme: false
    readonly property color disabledContent: Qt.alpha(palette.m3onSurface, 0.38)
    readonly property color disabledContainer: Qt.alpha(palette.m3onSurface, 0.12)
    readonly property var palette: night ? colours("#1d3027", "#18271f", "#4c6b52", "#e6efdf", "#a9bba6", "#3da9cfa0", "#f2e08a") : colours("#24331a", "#1f2b17", "#61773b", "#f6f9ea", "#c3cfae", "#47c0d76c", "#ffe14d")
    readonly property var tPalette: palette

    function colours(glass: string, well: string, picked: string, ink: string, dim: string, edge: string, accent: string): var {
        return {
            m3surfaceContainer: glass, m3surfaceContainerHigh: glass, m3surfaceContainerHighest: well, m3shadow: "#000000",
            m3onSurface: ink, m3onSurfaceVariant: dim, m3outlineVariant: edge,
            m3secondaryContainer: picked, m3onSecondaryContainer: ink, m3primary: picked, m3onPrimary: ink,
            // The one highlight: what is being selected
            m3secondary: accent, m3onSecondary: glass
        };
    }

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/touch-grass.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.night = JSON.parse(text()).active === "night"; } catch (e) { console.warn("touch-grass.json:", e.message); } }
    }
}

pragma Singleton

import QtQuick
import Quickshell

// Sizes, fonts and motion as in Caelestia ("Buttery Silk", font scale 0.95)
Singleton {
    readonly property var rounding: ({ extraSmall: 4, small: 8, medium: 12, large: 16, full: 9999, scale: 1 })
    readonly property var padding: ({ extraSmall: 4, small: 8, medium: 12, large: 16 })
    readonly property var spacing: ({ small: 4 })
    readonly property var font: ({
        body: { small: Qt.font({ pointSize: 11 }) },
        icon: { small: Qt.font({ family: "Material Symbols Rounded", pointSize: 14 }), medium: Qt.font({ family: "Material Symbols Rounded", pointSize: 17 }) }
    })
    readonly property var anim: ({
        enabled: true,
        durations: { small: 200, normal: 400, large: 600, extraLarge: 1000, expressiveFastSpatial: 360, expressiveDefaultSpatial: 520, expressiveSlowSpatial: 680, expressiveFastEffects: 160, expressiveDefaultEffects: 220, expressiveSlowEffects: 320 },
        standard: curve([0.2, 0, 0, 1, 1, 1]),
        emphasized: curve([0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]),
        expressiveFastSpatial: curve([0.10, 0.95, 0.15, 1.08, 1, 1]),
        expressiveDefaultSpatial: curve([0.05, 0.90, 0.10, 1.05, 1, 1]),
        expressiveSlowSpatial: curve([0.05, 0.85, 0.10, 1.02, 1, 1]),
        expressiveFastEffects: curve([0.20, 0.90, 0.30, 1, 1, 1]),
        expressiveDefaultEffects: curve([0.16, 1, 0.30, 1, 1, 1]),
        expressiveSlowEffects: curve([0.15, 1, 0.25, 1, 1, 1])
    })

    function curve(points: var): var { return { type: Easing.BezierSpline, bezierCurve: points }; }
    function clamp(value: real, low: real, high: real): real { return Math.max(low, Math.min(value, high)); }
    function pixelAlign(outer: real, inner: real): real { const c = (outer - inner) / 2; return Math.round(c) - c; }
}

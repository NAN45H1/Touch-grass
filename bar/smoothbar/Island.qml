import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// One piece of glass. KWin 6.6 cannot blur behind parts of a window, so the
// blur is the wallpaper itself: loaded tiny and stretched back over the screen.
Rectangle {
    id: root
    height: 40
    radius: Math.min(height / 2, 23)
    color: "transparent"
    property bool bare: false       // Its glass is the panel's for now, only what is on it shows
    property bool lifts: false
    readonly property real lift: lifter.value * 3
    Springy { id: lifter; to: root.lifts ? 1 : 0; period: 45; damping: 0.82 }
    RectangularShadow {
        visible: !root.bare
        anchors.fill: parent
        z: -1
        radius: parent.radius
        blur: 18
        color: Qt.rgba(0, 0, 0, 0.35)
    }
    ClippingRectangle {
        visible: !root.bare
        anchors.fill: parent
        radius: parent.radius
        color: Smooth.sheet
        Image {
            visible: !Smooth.cfg.solid
            x: -root.x
            y: -root.y
            width: (root.QsWindow.window?.screen.width ?? 0) / Smooth.cfg.size
            height: (root.QsWindow.window?.screen.height ?? 0) / Smooth.cfg.size
            source: Smooth.picture
            sourceSize.width: 64
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
        }
    }
    Rectangle {
        visible: !root.bare
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Smooth.glass[0] }
            GradientStop { position: 1; color: Smooth.glass[1] }
        }
        border.color: Smooth.rim
    }
}

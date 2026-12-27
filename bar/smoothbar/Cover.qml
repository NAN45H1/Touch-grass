import QtQuick
import Quickshell.Widgets
ClippingRectangle {
    id: root
    property real size
    property var player: Smooth.player
    width: size; height: size
    color: Smooth.veil(0.12)
    Glyph { anchors.centerIn: parent; size: parent.size / 2; source: "emblem-music-symbolic"; color: Smooth.dim }
    Image { anchors.fill: parent; source: root.player?.trackArtUrl ?? ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(184, 184) }
}

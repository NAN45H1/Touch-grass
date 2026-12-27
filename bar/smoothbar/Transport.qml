import QtQuick
// Previous, play or pause, next
Row {
    id: root
    property var player: null
    spacing: 16
    Spot { name: "Previous"; width: 32; height: 32; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous()
        Glyph { anchors.centerIn: parent; size: 16; source: "media-skip-backward-symbolic" } }
    Spot { name: root.player?.isPlaying ? "Pause" : "Play"; width: 32; height: 32; enabled: root.player?.canTogglePlaying ?? false; onClicked: root.player.togglePlaying()
        Rectangle { anchors.fill: parent; radius: 16; color: Smooth.ink }
        Glyph { anchors.centerIn: parent; size: 16; color: Smooth.accentInk; source: root.player?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic" } }
    Spot { name: "Next"; width: 32; height: 32; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next()
        Glyph { anchors.centerIn: parent; size: 16; source: "media-skip-forward-symbolic" } }
}

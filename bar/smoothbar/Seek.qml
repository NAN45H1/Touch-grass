import QtQuick

// Where the song is; click or drag to go elsewhere
Item {
    id: root
    readonly property real length: Smooth.player?.length ?? 0
    property real position: 0
    height: 14
    visible: length > 0
    Timer { running: root.visible && !area.pressed; interval: 500; repeat: true; triggeredOnStart: true; onTriggered: root.position = Smooth.player?.position ?? 0 }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Smooth.veil(0.12)
        Rectangle { id: done; width: Math.max(4, parent.width * Math.max(0, Math.min(1, root.position / root.length))); height: 4; radius: 2; color: Smooth.accent } }
    Rectangle { visible: area.enabled && (area.containsMouse || area.pressed); width: 10; height: 10; radius: 5; color: Smooth.ink; x: done.width - 5; anchors.verticalCenter: parent.verticalCenter }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        enabled: Smooth.player?.canSeek ?? false
        Accessible.role: Accessible.Slider
        Accessible.name: "Position"
        function aim(x) { root.position = Math.max(0, Math.min(1, x / width)) * root.length; }
        onPressed: mouse => aim(mouse.x)
        onPositionChanged: mouse => { if (pressed) aim(mouse.x); }
        onReleased: Smooth.player.position = root.position
    }
}

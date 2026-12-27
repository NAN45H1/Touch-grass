import QtQuick

// A level to drag, click or scroll; `value` is 0 to 1
Item {
    id: root
    property string name
    property string icon
    property real value: 0
    readonly property bool held: area.pressed
    signal moved(real to)
    height: 38
    readonly property real end: icon ? 34 : 0
    Accessible.role: Accessible.Slider
    Accessible.name: name + " " + Math.round(value * 100) + "%"
    Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 16; source: root.icon; visible: root.icon !== "" }
    Item {
        id: track
        x: root.end; width: root.width - x - (root.icon ? 8 : 0); height: parent.height
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Smooth.veil(0.12)
            Rectangle { height: 6; radius: 3; color: Smooth.leaf; width: Math.max(6, knob.x + 7) } }
        Rectangle { id: knob; width: 14; height: 14; radius: 7; color: Qt.tint(Smooth.leaf, Smooth.veil(0.35)); anchors.verticalCenter: parent.verticalCenter; x: (track.width - 14) * Math.max(0, Math.min(1, root.value)) }
        MouseArea {
            id: area
            anchors.fill: parent
            preventStealing: true
            function aim(x) { root.moved(Math.max(0, Math.min(1, (x - 7) / (width - 14)))); }
            onPressed: mouse => aim(mouse.x)
            onPositionChanged: mouse => aim(mouse.x)
            onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + event.angleDelta.y / 2400)))
        }
    }
}

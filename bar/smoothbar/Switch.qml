import QtQuick

Spot {
    id: root
    property bool on: false
    width: 44; height: 26; glow: false
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on
    Rectangle { anchors.fill: parent; radius: 13; color: root.on ? Smooth.leaf : Smooth.veil(0.16)
        Rectangle { width: 20; height: 20; radius: 10; y: 3; x: root.on ? 21 : 3; color: root.on ? Smooth.accentInk : Smooth.ink; Behavior on x { NumberAnimation { duration: 120 } } } }
}

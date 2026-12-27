import QtQuick
import Quickshell

// Something to click: lights up under the pointer and gives way when pressed
Item {
    id: root
    property string name
    property string tip         // Shown above the bar after a moment
    property var task: null     // An app of the bar, whose windows are shown instead
    property bool glow: true
    property bool deep: false   // Can be clicked down to the edge of the screen
    property real loose: 0      // Can be dragged after this many units
    property bool dragging: false
    signal clicked(var mouse)
    signal wheel(real steps)
    signal dragged(real x)      // On the stage of the bar
    signal dropped()
    readonly property alias hovered: area.containsMouse
    readonly property alias pushed: press.value
    opacity: enabled ? 1 : 0.35
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: root.clicked({ button: Qt.LeftButton, modifiers: 0 })
    scale: press.value
    Springy { id: press; to: area.pressed && !root.dragging ? 0.92 : 1; period: area.pressed ? 31 : 40; damping: area.pressed ? 1 : 0.42 }
    Rectangle {
        z: -1
        anchors.fill: parent
        radius: Math.min(height / 2, 16)
        color: Smooth.light ? "black" : "white"
        opacity: root.glow && area.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: area
        property real from: 0
        property bool moved: false
        readonly property Item stage: root.QsWindow.window?.stage ?? null
        anchors { fill: parent; topMargin: root.deep && Smooth.cfg.edge === "top" ? -18 : 0; bottomMargin: root.deep && Smooth.cfg.edge !== "top" ? -18 : 0 }
        hoverEnabled: true
        preventStealing: root.loose > 0
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onContainsMouseChanged: {
            if (containsMouse) Smooth.hot = root;
            else if (Smooth.hot === root) Smooth.hot = null;
        }
        onPressed: mouse => { from = mapToItem(stage, mouse.x, 0).x; moved = false; }
        onPositionChanged: mouse => {
            if (!root.loose || !(pressedButtons & Qt.LeftButton)) return;
            const x = mapToItem(stage, mouse.x, 0).x;
            if (!root.dragging && Math.abs(x - from) > root.loose) root.dragging = moved = true;
            if (root.dragging) root.dragged(x);
        }
        function letGo() { if (root.dragging) { root.dragging = false; root.dropped(); } }
        onReleased: letGo()
        onCanceled: letGo()
        onClicked: mouse => { if (!moved) root.clicked(mouse); }
        onWheel: event => root.wheel(event.angleDelta.y / 120)
    }
    Component.onDestruction: if (Smooth.hot === root) Smooth.hot = null
}

import QtQuick

// A title that moves along when it is too long, a while at a time
Item {
    id: root
    property string text
    property alias font: one.font
    property alias color: one.color
    readonly property bool moving: Smooth.cfg.marquee && one.implicitWidth > width + 1 && width > 0
    implicitWidth: one.implicitWidth; implicitHeight: one.implicitHeight; height: implicitHeight
    clip: moving
    Row {
        id: strip
        spacing: 36
        Label { id: one; text: root.text; width: root.moving ? implicitWidth : root.width }
        Label { visible: root.moving; text: root.text; font: one.font; color: one.color }
    }
    // In whole steps by a timer: an animation would draw the window at every frame of the screen
    property bool resting: true
    onTextChanged: again()
    onMovingChanged: again()
    function again() { strip.x = 0; resting = true; rest.interval = 2500; if (rest.running) rest.restart(); }
    readonly property bool going: moving && visible && Smooth.seen > 0
    Timer { id: rest; running: root.going && root.resting; onTriggered: root.resting = false }
    Timer { running: root.going && !root.resting; interval: 40; repeat: true
        onTriggered: { strip.x -= 1.5; if (strip.x <= -(one.implicitWidth + 36)) { strip.x = 0; rest.interval = 8500; root.resting = true; } } }
}

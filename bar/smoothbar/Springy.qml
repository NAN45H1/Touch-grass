import QtQuick
import "spring.js" as Spring

// A number that springs to `to` with the same motion as the blob.
QtObject {
    id: root
    property real to: 1
    property real from: to
    property real period: 45
    property real damping: 0.55
    property real wait: 0      // ms before it sets off
    property bool enabled: true
    property real value: 1
    property bool ready: false
    readonly property var spring: Spring.make(1)
    function go() {
        if (!ready) return;
        if (!enabled) { Spring.snap(spring, to); value = to; frames.running = false; return; }
        // Everything here is around 1, where the pixel thresholds are too coarse
        Spring.aim(spring, to * 1000, period / Smooth.cfg.speed, Smooth.cfg.calm ? Math.max(1, damping) : damping, 0, wait);
        if (!frames.running) frames.fresh = true;
        frames.running = true;
    }
    // Starts over from another value
    function start(at) { Spring.snap(spring, at * 1000); value = at; go(); }
    onToChanged: go()
    Component.onCompleted: { Spring.snap(spring, from * 1000); value = from; ready = true; if (from !== to) go(); }
    property FrameAnimation frames: FrameAnimation {
        property bool fresh: false
        running: false
        // The first frame would count the time it took to load what is shown, and jump over the start
        onTriggered: { const dt = Math.min(frameTime, fresh ? 0.017 : 0.034); fresh = false; if (!Spring.step(root.spring, dt)) running = false; root.value = root.spring.x / 1000; }
    }
}

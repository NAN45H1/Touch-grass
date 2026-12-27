import QtQuick

// The piece of glass above the bar: window previews, menus, apps without a place, names
Island {
    id: root
    required property var bar
    property string kind
    property var what: null
    property real middle: 0
    property bool open: false
    property bool melts: true          // Fades in and out; not when it is the island itself that grows
    property string owner: ""          // The island this has grown out of, until it has shrunk back to it
    readonly property var isle: owner ? bar.isles[owner] : null
    readonly property var owners: ({ clips: "pill", shot: "pill", quick: "status" })
    readonly property bool modal: open && !["windows", "tip", "shot"].includes(kind)
    readonly property alias hovered: over.hovered
    readonly property var views: ({ windows: "WindowsView.qml", menu: "MenuView.qml", more: "MoreView.qml", tip: "TipView.qml", start: "StartView.qml", quick: "QuickView.qml", clips: "ClipsView.qml", shot: "ShotView.qml", home: "HomeView.qml" })
    function show(kind, middle, what) {
        const old = open, was = owner, grows = !Smooth.cfg.floating && owners[kind] || "";
        melts = !grows;
        owner = "";
        root.kind = kind; root.middle = middle; root.what = what;
        loader.setSource("");
        loader.setSource(views[kind] ?? "ExtraView.qml", { what: what, bar: bar, pop: root });
        open = true;
        if (grows) {
            const i = bar.isles[grows];
            owner = grows;
            if (was !== grows) { wide.start(i.width); tall.start(i.height); }
            grow.start(1);
        } else if (!old || was) { tall.start(goalHeight); wide.start(goalWidth); left.start(goalX); grow.start(0.95); }
    }
    function close() { open = false; }
    // The panel is the island once more
    readonly property bool back: !open && owner !== "" && Math.abs(width - isle.width) < 0.5 && Math.abs(height - isle.height) < 0.5
    onBackChanged: if (back) Qt.callLater(() => { if (back) owner = ""; })
    function boxed() { const p = mapToItem(null, 0, 0); return [p.x, p.y, width * bar.size, height * bar.size].map(Math.round); }
    function spots() { return open ? loader.item?.report?.() ?? null : null; }

    readonly property real goalWidth: loader.item?.implicitWidth ?? 40
    readonly property real goalHeight: loader.item?.implicitHeight ?? 30
    readonly property real goalX: Math.max(8, Math.min(bar.wide - goalWidth - 8, middle - goalWidth / 2))
    Springy { id: wide; to: root.isle && !root.open ? root.isle.width : root.goalWidth; period: root.open ? 67 : 53; damping: root.open ? 0.78 : 1 }
    Springy { id: tall; to: root.isle && !root.open ? root.isle.height : root.goalHeight; period: root.open ? 67 : 53; damping: root.open ? 0.78 : 1 }
    Springy { id: left; to: root.goalX; period: 67; damping: 0.78 }
    Springy { id: grow; to: root.kind === "shot" && !root.open && !root.owner ? 0.12 : 1; period: 67; damping: 0.78 }
    // Out of the pill it starts at the pill's edge; floating, it stays clear of a pill that has grown for a notification
    readonly property real reach: owner === "pill" ? -Smooth.cfg.homeTall / 2 : owner ? -20 : kind === "start" || Smooth.cfg.floating && (kind === "home" || kind in owners) ? (Smooth.cfg.magnify ? 39 : 33) : 31
    // Not rounded: the edge that stays in place would tremble while the panel grows
    x: owner ? bar.row[owner]?.x ?? 0 : left.value
    y: bar.atTop ? bar.line + reach + (isle?.lift ?? 0) : bar.line - reach - height - (isle?.lift ?? 0)
    z: owner && (!open || isle.opacity > 0) ? -1 : 0      // What is on the island fades above it
    width: wide.value
    height: tall.value
    radius: Math.min(height / 2, kind === "menu" ? 18 : kind === "tip" ? 11 : kind === "start" || kind === "home" || kind in owners ? 28 : 24)
    scale: grow.value
    transformOrigin: bar.atTop ? Item.Top : Item.Bottom
    opacity: bar.hauling ? 0 : open || owner ? 1 : 0
    visible: opacity > 0 || bar.hauling     // What is dragged must not go before the button is let go
    onVisibleChanged: if (!visible) loader.setSource("")    // Ends the live pictures
    Behavior on opacity { enabled: root.melts; NumberAnimation { duration: root.kind === "shot" && !root.open ? 320 : 140 } }
    HoverHandler { id: over }
    // Read ahead, so the first opening does not wait for it
    property var ready: []
    Timer { running: true; interval: 3000; onTriggered: root.ready = Object.values(root.views).concat("ExtraView.qml").map(v => Qt.createComponent(v, Component.Asynchronous)) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }      // Beside the buttons is still the panel
    Item {
        anchors.fill: parent
        clip: true
        Loader {
            id: loader
            focus: true
            // Lies where the panel begins, so growing uncovers it
            // Not by anchors: an anchor that is taken away leaves the last place behind, also for the next panel
            x: root.owner === "pill" ? (parent.width - width) / 2 : root.owner === "status" ? parent.width - width : 0
            width: item?.implicitWidth ?? 0; height: item?.implicitHeight ?? 0
            onLoaded: { item.forceActiveFocus(); appear.restart(); }
            NumberAnimation { id: appear; target: loader; property: "opacity"; from: 0; to: 1; duration: 150 }
            NumberAnimation { target: loader; property: "opacity"; to: 0; duration: 80; running: !root.open && root.owner !== "" }
        }
    }
}

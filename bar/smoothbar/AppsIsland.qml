import QtQuick
import Quickshell
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TM

Island {
    id: root
    required property var bar
    property real space: 400
    readonly property real slot: 42
    // Apps that find no room go behind a button, but four always stay
    property int count: 0
    readonly property int room: Math.max(4, Math.floor((space - 10) / slot) - 1)
    readonly property bool crowded: count > room
    readonly property int fit: crowded ? Math.max(4, room - 1) : count
    width: 10 + slot * (1 + fit + (crowded ? 1 : 0))

    function taskAt(place) { for (let i = 0; i < repeater.count; i++) if (repeater.itemAt(i)?.place === place) return repeater.itemAt(i); return null; }
    readonly property alias starter: launcher
    // With a bar on every screen, one may leave out what is on the others
    readonly property bool picky: Smooth.cfg.allScreens && (Smooth.cfg.appsOn === "own" || Smooth.cfg.appsOn === "main" && bar.modelData !== Quickshell.screens[0])
    function list() { return [...Array(count).keys()].map(p => taskAt(p)).map(t => t && ({ name: t.model.display, url: t.url, windows: t.windows, active: t.active, minimized: t.model.IsMinimized === true, x: Math.round(t.mapToItem(null, slot / 2, 0).x) })); }
    function number() {     // Hidden apps take no place
        let n = 0;
        for (let i = 0; i < repeater.count; i++) { const t = repeater.itemAt(i); if (t) t.place = t.hiddenApp ? -1 : n++; }
        count = n;
    }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.bar.barMenu(root) }
    HoverHandler { id: pointer; margin: 11 }
    readonly property real at: bar.pointAt >= 0 ? bar.pointAt : pointer.point.position.x - 5
    Springy { id: lens; to: Smooth.cfg.magnify && (pointer.hovered || root.bar.pointAt >= 0) ? 1 : 0; period: 45; damping: 0.82 }
    // Grows most right under the pointer, and not at all 92 away from it
    function growth(middle) {
        const near = Math.max(0, 1 - Math.abs(at - middle) / 92);
        return 1 + 0.4 * lens.value * near * near * (3 - 2 * near);
    }
    readonly property int ground: bar.atTop ? Item.Top : Item.Bottom

    Item {
        x: 5; width: root.slot; height: 40
        Grid {
            anchors.centerIn: parent
            columns: 2; spacing: 3
            scale: root.growth(root.slot / 2) * launcher.pushed
            rotation: turn.value
            Springy { id: turn; to: root.bar.starting ? 45 : 0; period: 53; damping: 0.6 }
            transformOrigin: root.ground
            Repeater { model: 4; Rectangle { width: 8; height: 8; radius: 3; color: Smooth.leaf; opacity: index === 1 || index === 2 ? 0.7 : 1; required property int index } }
        }
        Spot {
            id: launcher
            name: "Start"; anchors.centerIn: parent; width: 36; height: 32
            loose: 9; deep: true
            onDragged: x => { root.bar.quiet(); root.bar.carry("apps", x); }
            onDropped: root.bar.drop("apps")
            onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.powerMenu(launcher) : root.bar.start()
        }
    }
    Repeater {
        id: repeater
        model: Smooth.tasks
        onCountChanged: Qt.callLater(root.number)
        Item {
            id: task
            required property int index
            required property var model
            property int place: -1
            readonly property string url: String(model.LauncherUrlWithoutIcon ?? "")
            readonly property bool hiddenApp: Smooth.cfg.hidden.includes(url) || root.picky && (all ? !here.length : bar.modelData !== Quickshell.screens[0])
            readonly property var bar: root.bar
            readonly property int all: model.IsLauncher === true || model.IsStartup === true ? 0 : model.IsGroupParent ? model.ChildCount : 1
            readonly property var here: root.picky && all ? Smooth.stays.filter(w => w.url === url && w.screen === root.bar.spot) : []
            readonly property int windows: root.picky ? here.length : all
            readonly property bool active: model.IsActive === true
            readonly property bool alert: model.IsDemandingAttention === true
            readonly property var icon: Smooth.cfg.icons[url] ?? model.decoration
            readonly property bool pinned: { Smooth.tasks.launcherList; return Smooth.tasks.launcherPosition(url) >= 0; }
            onIndexChanged: Qt.callLater(root.number)
            onHiddenAppChanged: Qt.callLater(root.number)
            onPlaceChanged: if (!spot.dragging) { if (was < 0) glide.start(place * root.slot); was = place; }
            property int was: -1
            onWindowsChanged: if (windows > 0) hop.left = 0
            onAlertChanged: if (alert) hop.go(1, 15)
            Component.onCompleted: if (model.IsStartup === true) hop.go(8, 15)

            visible: place >= 0 && place < root.fit
            width: root.slot; height: 40
            property real held: NaN
            x: 5 + root.slot + (isNaN(held) ? glide.value : held)
            z: spot.dragging ? 1 : 0
            Springy { id: glide; to: task.place * root.slot; period: 45; damping: 0.82 }

            function row(child) { return child === undefined ? Smooth.tasks.makeModelIndex(index) : Smooth.tasks.makeModelIndex(index, child); }
            function press() {
                root.bar.quiet();
                if (windows > 1) {      // Next window of the app
                    let on = -1;
                    const rows = [...Array(all).keys()].map(i => row(i)).filter(r => !root.picky || Smooth.spotOf(Smooth.tasks.data(r, TM.AbstractTasksModel.ScreenGeometry)) === root.bar.spot);
                    rows.forEach((r, i) => { if (Smooth.tasks.data(r, TM.AbstractTasksModel.IsActive)) on = i; });
                    Smooth.tasks.requestActivate(rows[(on + 1) % rows.length]);
                } else if (active) Smooth.tasks.requestToggleMinimized(row());
                else { if (!windows) hop.go(8, 15); else hop.go(1, 6); Smooth.tasks.requestActivate(row()); }
            }
            function another() { hop.go(2, 15); Smooth.tasks.requestNewInstance(row()); }
            function menu() {
                const T = Smooth.tasks, open = windows > 0, url = task.url;
                root.bar.menu(task, [
                    open ? { text: "New window", icon: "window-new-symbolic", run: () => another() } : { text: "Open", icon: "window-symbolic", run: () => press() },
                    {},
                    pinned ? { text: "Unpin from the bar", icon: "window-unpin-symbolic", run: () => { T.requestRemoveLauncher(url); Smooth.savePins(); } }
                           : { text: "Pin to the bar", icon: "window-pin-symbolic", run: () => { T.requestAddLauncher(url); Smooth.savePins(); } },
                    Smooth.cfg.icons[url] ? { text: "Original icon", icon: "edit-undo-symbolic", run: () => Smooth.setIcon(url, "") }
                                          : { text: "Change icon…", icon: "viewimage-symbolic", run: () => Smooth.pickIcon(url) },
                    { text: "Hide from the bar", icon: "view-hidden-symbolic", run: () => Smooth.cfg.hidden = Smooth.cfg.hidden.concat([url]) }
                ].concat(open ? [{},
                    { text: windows > 1 ? "Close all windows" : "Close", icon: "window-close-symbolic", run: () => Smooth.indexesOf(url).forEach(i => Smooth.windows.requestClose(i)) },
                    { text: "End task", icon: "process-stop-symbolic", danger: true, run: () => Smooth.endTask(url) }] : []));
            }
            function carry(x) {     // Follows the pointer; neighbours give way when it passes their middle
                const at = x - root.x - 5 - root.slot;
                held = Math.max(0, Math.min((root.fit - 1) * root.slot, at - root.slot / 2));
                for (const step of [-1, 1]) {
                    if (step > 0 ? at < (place + 1.5) * root.slot : at > (place - 0.5) * root.slot) continue;
                    const next = root.taskAt(place + step);
                    if (next && next.place < root.fit) { Smooth.tasks.move(index, next.index); root.number(); }
                    return;
                }
            }

            Spot {
                id: spot
                name: task.model.display ?? ""
                tip: task.model.AppName || name
                task: task
                glow: false      // The growing icon says it already
                anchors.centerIn: parent
                width: root.slot; height: 34
                loose: 5; deep: true
                onDragged: x => { root.bar.quiet(); task.carry(x); }
                onDropped: { const from = task.held; task.held = NaN; glide.start(from); Smooth.tasks.syncLaunchers(); Smooth.savePins(); }
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) task.menu();
                    else if (mouse.button === Qt.LeftButton) mouse.modifiers & Qt.ShiftModifier ? task.another() : task.press();
                    else if (Smooth.cfg.middleCloses && task.windows > 0) Smooth.indexesOf(task.url).forEach(i => Smooth.windows.requestClose(i));
                    else task.another();
                }
            }
            Kirigami.Icon {
                source: task.icon
                // Drawn at twice its size, or it would blur while it grows
                readonly property real size: Smooth.cfg.iconSize
                width: size * 2; height: size * 2
                x: (parent.width - width) / 2
                y: root.bar.atTop ? 20 - size / 2 + 1 : 20 + size / 2 - 1 - height
                roundToIconSize: false
                opacity: task.model.IsMinimized === true ? 0.55 : 1
                scale: root.growth(root.slot * (task.place + 1.5)) / 2 * (spot.dragging ? 1.12 : spot.pushed)
                transformOrigin: root.ground
                transform: [
                    Scale { origin.x: 26; origin.y: root.bar.atTop ? 0 : 52; xScale: hop.wide; yScale: hop.tall },
                    Translate { y: hop.high * (root.bar.atTop ? 2 : -2) }
                ]
            }
            // Leaves the ground and lands again, a little squashed both times
            SequentialAnimation {
                id: hop
                property int left: 0
                property real up: 15
                property real high: 0
                property real wide: 1
                property real tall: 1
                function go(times, height) { left = times; up = height; if (!running) start(); }
                onFinished: if (--left > 0) start()
                component Step: ParallelAnimation {
                    id: step
                    property real part; property real high; property real wide; property real tall; property int curve: Easing.OutCubic
                    NumberAnimation { target: hop; property: "high"; to: step.high * hop.up; duration: 520 * step.part; easing.type: step.curve }
                    NumberAnimation { target: hop; property: "wide"; to: step.wide; duration: 520 * step.part }
                    NumberAnimation { target: hop; property: "tall"; to: step.tall; duration: 520 * step.part }
                }
                Step { part: 0.08; high: 0; wide: 1.08; tall: 0.88 }
                Step { part: 0.28; high: 1; wide: 0.95; tall: 1.07 }
                Step { part: 0.28; high: 0; wide: 1.1; tall: 0.88; curve: Easing.InCubic }
                Step { part: 0.16; high: 0.16; wide: 1; tall: 1 }
                Step { part: 0.20; high: 0; wide: 1; tall: 1; curve: Easing.InCubic }
            }
            Rectangle {
                visible: task.windows > 0
                width: task.active ? 16 : task.windows > 1 ? 9 : 4
                height: 3.4; radius: 1.7
                x: (parent.width - width) / 2; y: root.bar.atTop ? 2.6 : parent.height - 6
                color: task.alert ? Smooth.warn : task.active ? Smooth.accent : Smooth.faint
                Behavior on width { NumberAnimation { duration: 160 } }
            }
        }
    }
    Spot {
        visible: root.crowded
        name: "More apps"; tip: name; deep: true
        x: 5 + root.slot * (1 + root.fit) + 3; y: 4
        width: 36; height: 32
        onClicked: root.bar.more(this)
        Glyph { anchors.centerIn: parent; source: "view-more-horizontal-symbolic"; color: Smooth.dim }
    }
}

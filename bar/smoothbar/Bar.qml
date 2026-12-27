import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "row.js" as Row

// One screen. The window covers all of it, and lets clicks through wherever nothing is shown.
PanelWindow {
    id: win
    required property var modelData
    property bool held: false
    property real pointAt: -1
    readonly property bool atTop: Smooth.cfg.edge === "top"
    readonly property real gap: 8
    // Everything is drawn on the stage, which is what the size in the settings enlarges
    readonly property real size: Smooth.cfg.size
    readonly property real wide: width / size
    readonly property real tall: height / size
    readonly property alias stage: stage
    readonly property real line: atTop ? 31 : tall - 31         // Middle of the row
    function at(item) { return item.mapToItem(stage, item.width / 2, 0).x; }
    screen: modelData
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "dock"      // KWin takes the kind of window from this name; as any other window a bar this size counts as something full-screen
    WlrLayershell.layer: loud || hauling ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: modal || hauling ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // A preview stays clear of the bar that is there already
    exclusionMode: Smooth.preview ? ExclusionMode.Normal : ExclusionMode.Ignore
    exclusiveZone: 0
    mask: Region {
        item: win.modal ? all : null
        Region { item: status.enabled ? status.touch : null }
        Region { item: pill.touch }
        Region { item: apps.enabled ? apps.touch : null }
        Hole { n: 0 }
        Hole { n: 1 }
        Hole { n: 2 }
        Hole { n: 3 }
        Hole { n: 4 }
        Hole { n: 5 }
        Hole { n: 6 }
        Hole { n: 7 }
        Hole { n: 8 }
        Region { item: (pop.open || pop.owner) && pop.kind !== "tip" ? pop : null }
        Region { item: win.hides ? edge : null }
    }
    component Hole: Region { property int n; item: { const i = extras.count > n ? extras.itemAt(n) : null; return i?.visible && i.enabled ? i.touch : null; } }
    // An island can be clicked all the way down to the edge of the screen
    component Touch: Item { required property Item of; parent: stage; x: of.x; width: of.width; y: win.atTop ? 0 : of.y; height: Math.max(0, win.atTop ? of.y + of.height : win.tall - of.y) }
    PanelWindow {       // Keeps the place free, so windows do not go under the bar
        screen: win.modelData
        visible: !Smooth.preview && !win.hides && Smooth.cfg.reserve
        color: "transparent"
        anchors { left: true; right: true; top: win.atTop; bottom: !win.atTop }
        implicitHeight: 58 * win.size
        exclusiveZone: 58 * win.size
        WlrLayershell.namespace: "smoothbar-place"
        WlrLayershell.layer: WlrLayer.Bottom
        mask: Region {}
    }

    readonly property bool modal: pop.modal || pill.home || switcher.open
    function home(open) {
        quiet(); pop.close();
        if (Smooth.cfg.floating) { pill.home = false; if (open) pop.show("home", at(pill), null); }
        else pill.home = open;
    }
    // KWin leaves no window in front once the bar gives the keyboard back, so the one from before gets it
    property var before: null
    onModalChanged: { passKeys(modal); if (!modal) leave.restart(); }
    onHaulingChanged: passKeys(hauling)
    function passKeys(take) {
        const on = Smooth.windows.activeTask;
        if (take) { giving.stop(); if (on.valid) before = Smooth.windows.makePersistentModelIndex(on.row); }
        else giving.restart();
    }
    Timer { id: giving; interval: 80; onTriggered: { if (!Smooth.windows.activeTask.valid && win.before?.valid) Smooth.windows.requestActivate(win.before); win.before = null; } }
    readonly property bool homely: pill.home || pop.open && pop.kind === "home"
    readonly property bool starting: pop.open && pop.kind === "start"
    function start() { rest.stop(); if (starting) return pop.close(); pill.home = false; pop.show("start", at(apps.starter), null); }
    function show(kind, x) { rest.stop(); if (pop.open && pop.kind === kind) return pop.close(); pill.home = false; pop.show(kind, x, null); }
    function quick() { show("quick", Smooth.cfg.floating ? at(status) : status.middle()); }
    function clips() { show("clips", at(pill)); }
    function mixer() { rest.stop(); if (pop.open && pop.kind === "quick") return pop.close(); pill.home = false; pop.show("quick", Smooth.cfg.floating ? at(status) : status.middle(), "sound"); }
    function notes() { if (!homely) Smooth.tab = "notes"; home(!homely); }
    Binding { target: News; property: "hushed"; value: true; when: pop.open && pop.kind === "quick" }
    // A screenshot shows itself above the pill, then flies into it
    function offer() { if (!Shots.shot || modal) return; rest.stop(); fold.stop(); pop.show("shot", at(pill), Shots.shot); away.restart(); }
    Connections { target: Shots; function onTaken() { win.offer(); } }
    Connections { target: News; function onAskingChanged() { if (News.asking) { pop.close(); win.home(false); } } }
    Timer { id: away; interval: 6000; onTriggered: { if (pop.kind !== "shot" || !pop.open) return; if (pop.hovered) restart(); else pop.close(); } }
    readonly property bool offering: pop.open && pop.kind === "shot"
    function turn(back) { if (!switcher.open) { rest.stop(); pop.close(); pill.home = false; } switcher.step(back); }
    function app(n, another) { const t = apps.taskAt(n - 1); if (t) another ? t.another() : t.press(); }

    // Hiding. The edge of the screen brings the bar back.
    readonly property bool hides: Smooth.cfg.hide !== "never"
    readonly property bool covered: Smooth.places.some(r => r.x < modelData.x + modelData.width && r.x + r.width > modelData.x
        && (atTop ? r.y < modelData.y + 58 * size && r.y + r.height > modelData.y : r.y + r.height > modelData.y + modelData.height - 58 * size && r.y < modelData.y + modelData.height))
    // What is in front here decides, wherever the keyboard is. Over a full-screen window only the volume comes out, and over a game nothing.
    readonly property string spot: modelData.x + "," + modelData.y
    readonly property var front: Smooth.places.find(r => r.screen === spot) ?? null
    readonly property bool full: front?.full ?? false
    readonly property bool loud: full && pill.face === "flash" && !(Smooth.cfg.aside && Smooth.isGame(front.url))
    readonly property bool news: loud || News.asking && pill.face === "toast" || !full && ["toast", "flash", "code"].includes(pill.face)     // Brings the pill alone
    property bool wanted: false
    readonly property bool out: pop.open && !offering || pill.home || held || carrying || !full && (!hides || Smooth.cfg.hide === "covered" && !covered || wanted)
    property bool carrying: false
    // The pill is what moves by itself
    readonly property bool seen: pillTide.value < 0.99
    onSeenChanged: Smooth.seen += seen ? 1 : -1
    Component.onDestruction: if (seen) Smooth.seen--
    property real near: wide / 2       // Where the pointer touched the edge
    Timer { id: come; interval: 30; onTriggered: { leave.stop(); if (!win.out) { if (win.news) return; win.near = over.point.position.x; glow.at(win.near); } win.wanted = true; } }
    // shortcut: leaves by time, as the pointer cannot be seen once it is off the bar; Smooth waits for 80 units of distance
    Timer { id: leave; interval: 450; onTriggered: win.wanted = over.hovered && !win.stale }
    // A panel that takes the whole screen closed under a resting pointer: no word of leaving comes until it moves
    readonly property bool stale: !modal && !pop.open && (atTop ? over.point.position.y > 62 : over.point.position.y < tall - 62)
    component Tide: Springy {   // 0 on the bar, 1 out of sight; those near the pointer come first
        required property Item of
        readonly property bool out: win.out || of === pill && (win.news || win.offering)
        to: out ? 0 : 1
        wait: out ? Math.min(Math.abs(of.x + of.width / 2 - win.near) / 8, 120) : 0
        period: out ? 43 : 42
        damping: out ? 0.78 : 1
    }
    // The island under the pointer rises a little to meet it
    function lifted(i) { const p = over.point.position; return over.hovered && !modal && !carrying && !pop.owner && p.x >= i.x && p.x < i.x + i.width && (atTop ? p.y < line + 23 : p.y > line - 23); }
    readonly property real gone: (atTop ? -1 : 1) * 80

    // The order of the islands
    readonly property var isles: { const all = { status: status, pill: pill, apps: apps }; for (let i = 0; i < extras.count; i++) { const e = extras.itemAt(i); if (e) all[e.kind] = e; } return all; }
    // What the apps need at least: Start, four apps and "more". The islands furthest from the pill go first when it gets tight.
    readonly property var order: {
        const list = Smooth.cfg.order.filter(i => i in isles), mid = () => list.indexOf("pill");
        const need = () => list.reduce((n, i) => n + gap + (i === "apps" ? 266 : i === "pill" ? pill.rest : isles[i].slim), 8);
        while (need() > wide) {
            const extra = list.filter(i => i in Smooth.extras);
            if (!extra.length) break;
            const far = extra.reduce((a, b) => Math.abs(list.indexOf(b) - mid()) > Math.abs(list.indexOf(a) - mid()) ? b : a);
            list.splice(list.indexOf(far), 1);
        }
        return list;
    }
    // What has grown into a panel keeps its place; the others make room
    readonly property string grower: pill.grown ? "pill" : pop.owner
    function own(id) { return id === "pill" ? pill.rest : isles[id].width; }
    readonly property var row: Row.cornered(order.map(i => [i, own(i)]), wide, gap, 8, grower, pill.grown ? pill.width : pop.width)
    // The islands on the shorter side of the one in the middle get a little wider, so that it is exactly there
    // shortcut: by 40 each at most, beyond that the whole row is centred and the middle one is a little off
    readonly property var pads: {
        const all = order.filter((i, n) => i !== "desktop" || n < order.length - 1), c = all.indexOf(Smooth.cfg.centre), side = right => all.filter((i, n) => right ? n > c : n < c), sum = l => l.reduce((n, i) => n + gap + (i === "pill" ? pill.usual || pill.rest : isles[i].slim ?? isles[i].width), 0);
        if (c < 0) return {};
        const more = sum(side(true)) - sum(side(false)), who = side(more < 0).filter(i => i !== "pill" && i !== "apps");
        return Object.assign({}, ...who.map(i => ({ [i]: Math.min(40, Math.abs(more) / who.length) })));
    }
    Connections { target: Smooth.cfg; function onCentreChanged() { const all = Smooth.cfg.order.filter(i => i in win.isles), end = all[all.length - 1] === "desktop" ? all.splice(-1) : []; if (Smooth.cfg.centre) Smooth.cfg.order = Row.balance(all.map(i => [i, win.own(i)]), Smooth.cfg.centre).concat(end); } }
    function leftOf(id) { const p = row[id]; return !p ? 0 : pop.owner === id && !pill.grown ? p.rest : p.x; }
    function shows(id) { return id in row && !row[id].out; }
    // The island below a panel is not seen until the panel has shrunk back to it
    component Fade: Behavior { NumberAnimation { duration: 150 } }
    function veil(id) { return !shows(id) || pop.owner === id && pop.open ? 0 : 1; }
    component Slide: Springy { to: 0; from: 0; period: 45; damping: 0.82 }
    function carry(id, x) {     // The pointer holds an island in its middle; neighbours give way when it passes theirs
        const at = order.indexOf(id), me = isles[id];
        carrying = true;
        me.carried = x - me.width / 2;
        for (const step of [-1, 1]) {
            const next = isles[order[at + step]];
            if (!next) continue;
            const middle = leftOf(order[at + step]) + next.width / 2;
            if (step > 0 ? x < middle : x > middle) continue;
            const was = next.x, list = Smooth.cfg.order.slice(), a = list.indexOf(id), b = list.indexOf(order[at + step]);
            [list[a], list[b]] = [list[b], list[a]];
            if (id === Smooth.cfg.centre) Smooth.cfg.centre = "";      // The hand decides now
            Smooth.cfg.order = list;
            next.slide.start(was - leftOf(order[at]));
            return;
        }
    }
    function drop(id) {
        const me = isles[id], was = me.x;
        carrying = false;
        me.carried = NaN;
        me.slide.start(was - leftOf(id));
    }

    Item {
        id: stage
        width: win.wide; height: win.tall
        scale: win.size
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: if (win.hauling) { Smooth.cargo = null; pop.close(); }

        HoverHandler {
            id: over
            onHoveredChanged: hovered ? come.restart() : (come.stop(), leave.restart())
        }
        Item { id: all; anchors.fill: parent }
        Item { id: edge; width: parent.width; height: win.wanted ? 58 : 2; y: win.atTop ? 0 : parent.height - height }      // Once called, the bar stays while the pointer is between the islands too
        RectangularShadow {
            id: glow
            function at(x) { glow.x = x - width / 2; shine.restart(); }
            width: 220; height: 6
            y: win.atTop ? -4 : parent.height - 2
            radius: 3; blur: 40
            color: Smooth.accent
            opacity: 0
            SequentialAnimation { id: shine
                NumberAnimation { target: glow; property: "opacity"; to: 0.9; duration: 70 }
                NumberAnimation { target: glow; property: "opacity"; to: 0; duration: 350 }
            }
        }
        MouseArea { anchors.fill: parent; enabled: win.modal; acceptedButtons: Qt.AllButtons; onPressed: { win.home(false); switcher.end(); } }

        StatusIsland {
            id: status
            bar: win
            property real carried: NaN
            property Springy slide: Slide {}
            Tide { id: statusTide; of: status }
            x: isNaN(carried) ? win.leftOf("status") + slide.value : carried
            opacity: win.veil("status"); Fade on opacity {}
            enabled: opacity > 0
            y: win.line - height / 2 + win.gone * statusTide.value + (win.atTop ? lift : -lift)
            lifts: win.lifted(status)
            bare: pop.owner === "status"
            property Item touch: Touch { of: status }
        }
        PillIsland {
            id: pill
            bar: win
            property real carried: NaN
            property Springy slide: Slide {}
            Tide { id: pillTide; of: pill }
            x: win.leftOf("pill") + slide.value
            opacity: win.veil("pill"); Fade on opacity {}
            y: (win.atTop ? win.line - pill.high / 2 + lift : win.line + pill.high / 2 - height - lift) + win.gone * pillTide.value
            lifts: win.lifted(pill)
            bare: pop.owner === "pill"
            property Item touch: Touch { of: pill }
        }
        AppsIsland {
            id: apps
            bar: win
            space: win.wide - 16 - win.order.reduce((n, i) => n + (i === "apps" ? 0 : win.own(i) + win.gap), 0)
            property real carried: NaN
            property Springy slide: Slide {}
            Tide { id: appsTide; of: apps }
            x: isNaN(carried) ? win.leftOf("apps") + slide.value : carried
            opacity: win.veil("apps"); Fade on opacity {}
            enabled: opacity > 0
            y: win.line - height / 2 + win.gone * appsTide.value
            property Item touch: Touch { of: apps }
        }

        Repeater {
            id: extras
            model: Object.keys(Smooth.extras)
            ExtraIsland {
                id: extra
                required property string modelData
                kind: modelData
                bar: win
                visible: win.order.includes(kind)
                enabled: opacity > 0
                opacity: win.veil(kind); Fade on opacity {}
                property real carried: NaN
                property Springy slide: Slide {}
                Tide { id: extraTide; of: extra }
                x: isNaN(carried) ? win.leftOf(kind) + slide.value : carried
                y: win.line - height / 2 + win.gone * extraTide.value + (win.atTop ? lift : -lift)
                lifts: win.lifted(extra)
                property Item touch: Touch { of: extra }
            }
        }

        Popover {
            id: pop
            bar: win
            onHoveredChanged: hovered ? fold.stop() : fold.restart()
        }

        Switcher { id: switcher; bar: win }


        Rectangle {         // Where it would land
            readonly property var to: Smooth.cargo?.to ?? null
            visible: !!to
            x: to ? (to.x - win.modelData.x) / win.size + 3 : 0; y: to ? (to.y - win.modelData.y) / win.size + 3 : 0
            width: (to?.width ?? 6) / win.size - 6; height: (to?.height ?? 6) / win.size - 6
            radius: 12; color: Qt.alpha(Smooth.accent, 0.12); border.color: Smooth.accent; border.width: 2
        }
        Loader {
            active: !!Smooth.cargo
            sourceComponent: Island {
                readonly property var c: Smooth.cargo
                x: c ? (c.at.x - win.modelData.x) / win.size - c.grip.x : 0; y: c ? (c.at.y - win.modelData.y) / win.size - c.grip.y : 0
                width: 230; height: 170; radius: 18
                Label { x: 10; y: 4; width: 210; height: 28; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12; text: parent.c?.title ?? "" }
                Item { x: 8; y: 34; width: 214; height: 128; LivePicture { model: Smooth.cargo?.model ?? null } }
            }
        }
    }

    // A window dragged by its preview: every screen draws its part of it, and marks where it would land.
    // shortcut: a preview next to another bar is a little off, as nobody tells where the free part of the screen begins
    readonly property bool hauling: Smooth.cargo?.by === win
    function haul(model, grip, p) {     // p: the pointer in this window
        const at = { x: modelData.x + p.x, y: modelData.y + p.y }, g = model.Geometry, own = Smooth.cargo?.by === win ? Smooth.cargo : null;
        const home = own?.home ?? (atTop ? Qt.rect(pop.x, 0, pop.width, pop.y + pop.height) : Qt.rect(pop.x, pop.y, pop.width, tall - pop.y)), x = p.x / size, y = p.y / size, inside = (b) => x >= b.x && x < b.x + b.width && y >= b.y && y < b.y + b.height;
        const back = inside(home) || order.some(i => shows(i) && inside(isles[i])), to = Quickshell.screens.find(s => at.x >= s.x && at.x < s.x + s.width && at.y >= s.y && at.y < s.y + s.height);
        const whole = model.IsMaximized === true || model.IsFullScreen === true, here = to && model.ScreenGeometry?.x === to.x && model.ScreenGeometry?.y === to.y, strip = Smooth.preview || hides || !Smooth.cfg.reserve ? 0 : 58 * size;
        const free = to && { x: to.x, y: to.y + (atTop ? strip : 0), width: to.width, height: to.height - strip };
        Smooth.cargo = { by: win, model: model, title: model.display ?? "", uuid: String(model.WinIdList?.[0] ?? ""), grip: grip, at: at, home: home,
            to: back || !to || whole && here && !model.IsMinimized ? null : whole ? free : Row.land(g, at, free) };
    }
    function unload() { const c = Smooth.cargo; Smooth.cargo = null; pop.close(); if (c?.to) Smooth.carry(c.uuid, c.at); }

    // Previews and tips, by what the pointer rests on
    Connections {
        target: Smooth
        function onHotChanged() {
            const s = Smooth.hot;
            if (win.modal || win.carrying || win.offering || Smooth.cargo) return;
            if (s && s.QsWindow.window !== win) return;
            rest.stop();
            if (pop.kind === "tip") pop.close();
            // From one app's windows to the next without waiting; who has just called the bar is still looking for something
            const shown = pop.open && pop.kind === "windows", windows = s?.task?.windows > 0;
            if (windows || s?.tip && Smooth.cfg.names) { rest.interval = shown && windows ? 60 : hides && wanted && atEdge() ? 1000 : 450; rest.restart(); }
            if (shown && pop.what === s?.task && windows) fold.stop();
            else if (!pop.hovered) fold.restart();
        }
    }
    Timer {
        id: rest
        onTriggered: {
            const s = Smooth.hot;
            if (!s || win.offering || win.modal || win.carrying || s.dragging || Smooth.cargo) return;
            const x = at(s);
            if (s.task?.windows > 0) pop.show("windows", x, s.task);
            else if (s.tip) pop.show("tip", x, s.tip);
            fold.stop();
        }
    }
    Timer { id: fold; interval: 260; onTriggered: if (!win.hauling && !pop.modal && !pop.hovered && !win.offering && !(pop.kind === "windows" && Smooth.hot?.task && Smooth.hot.task === pop.what)) pop.close() }
    function atEdge() { const y = over.point.position.y; return atTop ? y <= 6 : y >= tall - 6; }
    function menu(item, rows) { rest.stop(); pop.show("menu", at(item), rows); }
    function more(item) { rest.stop(); pop.show("more", at(item), apps); }
    function quiet() { rest.stop(); if (!pop.modal) pop.close(); }

    function radio(text, key, value) { return { text: text, checked: Smooth.cfg[key] === value, run: () => Smooth.cfg[key] = value }; }
    function flip(text, key) { return { text: text, checked: Smooth.cfg[key], run: () => Smooth.cfg[key] = !Smooth.cfg[key] }; }
    function islandMenu(item) { menu(item, Object.entries(Smooth.extras).map(([kind, name]) => ({ text: name, checked: Smooth.cfg.order.includes(kind), run: () => Smooth.flipExtra(kind) }))); }
    function barMenu(item) {
        const hidden = Smooth.cfg.hidden.length;
        menu(item, [
            { text: "Settings", icon: "configure-symbolic", run: () => Smooth.settings("general") }, {},
            radio("Always show the bar", "hide", "never"), radio("Hide when a window covers it", "hide", "covered"), radio("Always hide", "hide", "always"), {},
            { text: "Bar at the top", checked: atTop, run: () => Smooth.cfg.edge = atTop ? "bottom" : "top" },
            flip("Icons grow under the pointer", "magnify"), flip("Middle click closes", "middleCloses")
        ].concat(hidden ? [{ text: "Show hidden apps (" + hidden + ")", icon: "view-visible-symbolic", run: () => Smooth.cfg.hidden = [] }] : []).concat([
            {}, { text: "What is on the bar", icon: "view-list-icons-symbolic", run: () => islandMenu(pill) }, { text: "System monitor", icon: "utilities-system-monitor-symbolic", run: () => Smooth.run(["plasma-systemmonitor"]) },
            { text: "Restart the bar", icon: "view-refresh-symbolic", run: () => Quickshell.reload(true) },
            { text: "Use KDE's panel instead", icon: "window-close-symbolic", run: () => Smooth.turnOff() }
        ]));
    }
    function powerMenu(item) {
        menu(item, [
            { text: "Lock", icon: "system-lock-screen-symbolic", run: () => Smooth.run(["loginctl", "lock-session"]) },
            { text: "Sleep", icon: "system-suspend-symbolic", run: () => Smooth.run(["systemctl", "suspend"]) },
            { text: "Sign out", icon: "system-log-out-symbolic", run: () => Smooth.ask("promptLogout") }, {},
            { text: "Restart", icon: "system-reboot-symbolic", run: () => Smooth.ask("promptReboot") },
            { text: "Shut down", icon: "system-shutdown-symbolic", run: () => Smooth.ask("promptShutDown") }
        ]);
    }

    function demo(what, n) { what === "windows" ? pop.show("windows", at(apps.taskAt(n)), apps.taskAt(n)) : what === "menu" ? apps.taskAt(n).menu() : what === "bar" ? barMenu(pill) : pop.close(); }
    function report() {
        const box = i => { const p = i.mapToItem(null, 0, 0); return [p.x, p.y, i.width * size, i.height * size].map(Math.round); };
        return { order: order.filter(shows), full: full, loud: loud, wide: [width, height].map(Math.round), cargo: Smooth.cargo ? { to: Smooth.cargo.to } : null, owner: pop.owner, extras: order.filter(i => i in Smooth.extras).map(i => [i].concat(box(isles[i]))), status: box(status), pill: box(pill), apps: box(apps), out: out, covered: covered, face: pill.face, song: Smooth.player?.trackTitle ?? "", home: homely, spots: pill.home ? pill.report() : homely ? pop.spots() : [], pop: pop.open ? pop.kind : "", popBox: pop.boxed(), rows: pop.spots(), switcher: switcher.open ? switcher.report() : null, start: Math.round(at(apps.starter) * size), tasks: apps.list() };
    }
}

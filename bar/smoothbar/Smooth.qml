pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import org.kde.taskmanager as TM

// What every part of the bar shares: settings, colours, windows, music, sound
Singleton {
    id: root
    readonly property bool preview: Quickshell.env("SMOOTHBAR_PREVIEW") === "1"
    readonly property string home: Quickshell.env("HOME")
    readonly property string state: Quickshell.env("XDG_STATE_HOME") || home + "/.local/state"
    // Smooth's two palettes
    readonly property bool light: cfg.theme === "light" || (cfg.theme === "auto" && Application.styleHints.colorScheme === Qt.Light)
    readonly property real hue: Math.max(accent.hslHue, 0)
    // "Touch grass": colours of its own by day and by night. Leaf is for what is normal, the accent for the one thing that matters.
    readonly property var day: ({ glass: "#24331a", well: "#1f2b17", ink: "#f6f9ea", dim: "#c3cfae", leaf: "#a1bb57", edge: "#47c0d76c", bad: "#ff9c8a", accent: "#ffe14d" })
    readonly property var dark: ({ glass: "#1d3027", well: "#18271f", ink: "#e6efdf", dim: "#a9bba6", leaf: "#86ad84", edge: "#3da9cfa0", bad: "#f0a08c", accent: "#f2e08a" })
    readonly property bool grass: cfg.theme === "grass"
    property bool night: false          // The desktop's switch says so
    property real dusk: night ? 1 : 0
    Behavior on dusk { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    readonly property var set: grass ? Object.keys(day).reduce((all, k) => Object.assign(all, { [k]: blend(Qt.color(day[k]), Qt.color(dark[k]), dusk) }), {}) : null
    function blend(a, b, t) { const m = c => a[c] + (b[c] - a[c]) * t; return Qt.rgba(m("r"), m("g"), m("b"), m("a")); }
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/touch-grass.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.night = JSON.parse(text()).active === "night"; } catch (e) { console.warn("touch-grass.json:", e.message); } }
        onLoadFailed: root.night = false
    }
    readonly property color leaf: set ? set.leaf : accent
    readonly property color ink: set ? set.ink : light ? "#16161a" : "#f6f6f8"
    readonly property color dim: set ? set.dim : light ? Qt.rgba(0, 0, 0, 0.62) : Qt.rgba(1, 1, 1, 0.66)
    readonly property color faint: set ? Qt.alpha(set.dim, 0.85) : light ? Qt.rgba(0, 0, 0, 0.44) : Qt.rgba(1, 1, 1, 0.42)
    readonly property color sheet: set ? set.glass : light ? Qt.hsla(hue, 0.16, 0.95, 1) : Qt.hsla(hue, 0.10, 0.09, 1)
    readonly property var glass: set ? [Qt.alpha(set.glass, cfg.tint), Qt.alpha(set.glass, cfg.tint)] : light ? [Qt.hsla(hue, 0.30, 0.97, 1 - (1 - cfg.tint) * 0.62), Qt.hsla(hue, 0.33, 0.93, Math.min(0.97, 1.06 - (1 - cfg.tint) * 0.62))]
        : [Qt.alpha(Qt.hsla(hue, 0.16, 0.075, 1), cfg.tint), Qt.alpha(Qt.hsla(hue, 0.20, 0.055, 1), Math.min(0.97, cfg.tint + 0.08))]
    readonly property color card: Qt.rgba(1, 1, 1, light ? 0.46 : 0.065)
    readonly property color well: set ? set.well : Qt.rgba(0, 0, 0, light ? 0.055 : 0.25)
    readonly property color rim: set ? set.edge : Qt.rgba(1, 1, 1, light ? 0.7 : 0.16)
    readonly property color warn: set ? set.bad : light ? "#b45309" : "#fbbf24"
    readonly property color bad: set ? set.bad : light ? "#dc2626" : "#f87171"
    readonly property color good: set ? leaf : light ? "#16a34a" : "#4ade80"
    readonly property color accentInk: set ? set.glass : light ? "#ffffff" : "#111114"
    // A little lighter than the glass, or darker on light glass; from 0.17 on it is what lies on top
    function veil(a) { return !light ? Qt.rgba(1, 1, 1, a) : a >= 0.17 ? Qt.rgba(1, 1, 1, 0.88) : Qt.rgba(0, 0, 0, a * 0.7); }
    function shade(from) { const c = Qt.color(from); return light ? Qt.hsla(Math.max(c.hslHue, 0), c.hslSaturation, Math.min(c.hslLightness, 0.42), 1) : c; }
    readonly property color accent: set && cfg.accent === day.accent ? set.accent : shade(cfg.accent === "system" ? palette.highlight : /^#[0-9a-f]{6}$/i.test(cfg.accent) ? cfg.accent : wallAccent)
    SystemPalette { id: palette }
    // The music wears the colours of its cover
    readonly property color songColour: cfg.albumColour && song ? strongest(cover.colors) ?? accent : accent
    function strongest(all) {
        const best = all.reduce((a, b) => !a || b.hslSaturation * (1 - Math.abs(b.hslLightness - 0.5)) > a.hslSaturation * (1 - Math.abs(a.hslLightness - 0.5)) ? b : a, null);
        return best && best.hslSaturation > 0.2 ? shade(Qt.hsla(Math.max(best.hslHue, 0), Math.max(0.5, best.hslSaturation), Math.max(0.6, Math.min(best.hslLightness, 0.72)), 1)) : null;
    }
    ColorQuantizer { id: cover; source: !/^https?:/.test(root.art) ? root.art : fetch.done === root.art ? "file://" + fetch.file(root.art) : ""; depth: 3; rescaleSize: 32 }
    // ColorQuantizer reads only local files, and Spotify gives a web address
    readonly property string art: cfg.albumColour ? player?.trackArtUrl ?? "" : ""
    onArtChanged: Qt.callLater(fetch.next)
    Process {
        id: fetch
        property string url: ""
        property string done: ""
        function file(url) { return Quickshell.env("XDG_RUNTIME_DIR") + "/smoothbar-cover-" + Qt.md5(url).slice(0, 1); }    // shortcut: at most 16 small files, the system clears them at logout
        function next() {
            if (running || !/^https?:/.test(root.art) || root.art === url)
                return;
            url = root.art;
            done = "";
            command = ["curl", "-sfL", "--proto", "=http,https", "--max-time", "10", "--max-filesize", "5000000", "-o", file(url), "--", url];
            running = true;
        }
        onExited: code => { if (code === 0) done = url; next(); }
    }
    readonly property bool twelve: cfg.clock === "12" || (cfg.clock === "auto" && /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat)))
    function time(d) { return Qt.formatDateTime(d, twelve ? "h:mm AP" : "HH:mm"); }
    function level(n) { return n ? Qt.alpha(leaf, [0.3, 0.5, 0.75, 1][n - 1]) : veil(0.09); }    // GitHub's five shades
    // The islands that can be switched off
    readonly property var extras: ({ memory: "Memory", cpu: "Processor", disk: "Disks", network: "Network", screen: "Screen time", wallpaper: "Wallpaper", github: "GitHub", ai: "AI limits", desktop: "Show desktop" })
    readonly property var isles: Object.assign({ pill: "Music", apps: "Apps", status: "Volume and battery" }, extras)
    function flipExtra(kind) { cfg.order = cfg.order.includes(kind) ? cfg.order.filter(i => i !== kind) : kind === "desktop" ? cfg.order.concat([kind]) : [kind].concat(cfg.order); }
    // As Win+D does it; KWin's own showDesktop ends as soon as the program that asked has ended
    function showDesktop() { run(["gdbus", "call", "--session", "-d", "org.kde.kglobalaccel", "-o", "/component/kwin", "-m", "org.kde.kglobalaccel.Component.invokeShortcut", "Show Desktop"]); }

    readonly property alias cfg: cfg
    FileView {
        id: store
        path: Quickshell.env("SMOOTHBAR_CONFIG") || root.home + "/.config/smoothbar.json"
        watchChanges: true
        printErrors: false
        blockLoading: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.applyPins()
        JsonAdapter {
            id: cfg
            property var order: ["disk", "memory", "cpu", "status", "pill", "apps", "ai"]
            property string edge: "bottom"      // or "top"
            property string hide: "never"       // or "covered", "always"
            property int iconSize: 26
            property bool magnify: true
            property bool names: true
            property bool middleCloses: false
            property var pins: []
            property var hidden: []
            property var icons: ({})
            property int focusMinutes: 25
            property bool mondayFirst: true
            property var startPins: null        // Desktop file names; until one is changed, the bar's
            property string engine: "Google"
            property var trayPins: null         // Tray icons on the bar; until one is changed, all
            property bool quiet: false
            property string githubUser: ""
            property bool welcomed: false
            property string name: ""
            property string centre: ""           // The island chosen to have the others evenly on both sides
            property int homeWide: 0            // The pill, which opens Home; 0: as wide as what it says
            property int homeTall: 46
            property bool showTime: true        // Time and date at the end of the bar
            property string clock: "auto"       // or "24", "12"
            property string theme: "auto"       // or "light", "dark", "grass"
            property bool solid: false          // Plain glass instead of the blurred wallpaper
            property real tint: 0.62            // 0.3 to 0.95
            property string accent: ""          // "#rrggbb" or "system"; else from the wallpaper
            property string font: ""
            property bool calm: false
            property real speed: 1              // 0.72, 1 or 1.4
            property bool marquee: true
            property bool albumColour: true
            property bool allScreens: true
            property bool reserve: true
            property bool diskBusy: false       // The disk island shows how busy it is, not what is free
            property var homeOff: []            // Of "music", "timer", "stash", "todo", "notes", "calendar"
            property bool files: true
            property bool recent: true
            property bool allApps: true
            property bool inPill: true
            property bool codes: true
            property int seconds: 6
            property bool shots: true
            property var muted: []              // Apps whose notifications only wait in the list
            property bool fahrenheit: false
            property bool aiUsed: false         // AI limits as what is used, not what is left
            property string aiDetail: "rings"   // or "numbers", "names"
            property string aiWhich: "most"     // Limit on the bar: or "session", "week"
            property bool aiWarn: true
            property bool codex: true
            property bool t3: true
            property var aiOwn: []              // Files and https addresses with numbers of one's own
            property var aiSeats: ({})          // By account: "bar", "panel" or "hidden"
            property var calendars: []          // https addresses of .ics files
            property real size: 1               // 0.88, 1, 1.14 or 1.3
            property bool floating: false       // Panels open above the bar instead of growing out of it
            property string appsOn: "all"       // or "main": others show only their own; or "own"
            property bool aside: true           // Nothing at all comes out over a game
            property var town: null             // Of the weather: { name, lat, lon }
            property bool clipboard: true       // Remember what is copied
        }
    }

    // Until one is chosen here, the font of the Lite widgets. A thin cut ignores how bold text should be, so its family is asked for.
    property string widgets: ""
    FileView { path: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/litewidgets/look.ini"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: root.widgets = /^font=(.+)$/m.exec(text())?.[1] ?? "" }
    readonly property string family: { const all = Qt.fontFamilies(), want = cfg.font || widgets, full = want.replace(/ (Extra|Semi|Ultra|Demi)?(Thin|Light)$/i, ""); return [full + " SemiBold", full, want].find(f => all.includes(f)) ?? Application.font.family; }

    // Plasma's own wallpaper: a picture, or a folder with some in several sizes. Not for one that follows Lite Wallpaper.
    FileView {
        id: plasma
        property bool meant: false
        path: !meant ? "" : (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/plasma-org.kde.plasma.desktop-appletsrc"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { const m = /^\[Containments\]\[\d+\]\[Wallpaper\]\[org\.kde\.image\]\[General\]\n(?:[^\[\n].*\n)*?Image=(.+)$/m.exec(text()); if (!m) return; try { largest.file = decodeURIComponent(m[1].replace(/^file:\/\//, "").replace(/#.*$/, "")); largest.running = true; } catch (e) {} }
    }
    Process {
        id: largest
        property string file: ""
        command: ["sh", "-c", '[ -d "$1" ] && set -- "$(ls -S "$1"/contents/images/* | head -n 1)"; [ -f "$1" ] && printf %s "$1"', "sh", file]
        stdout: StdioCollector { onStreamFinished: if (text) root.picture = root.link(text) }
    }
    function link(file) { return "file://" + file.split("/").map(encodeURIComponent).join("/"); }
    // Lite Wallpaper notes what is on each screen, and a still picture of it when it moves
    property string picture: ""
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/lite-wallpaper/last-state.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            plasma.meant = false;
            try {
                const all = JSON.parse(text()).outputs, on = all.find(o => o.primary) ?? all[0], file = on?.poster || (on?.kind === "image" ? on.path : "");
                root.picture = file ? root.link(file) : "";
            } catch (e) { console.warn("last-state.json:", e.message); }
        }
        onLoadFailed: plasma.meant = true
    }
    ColorQuantizer { id: walls; source: root.picture; depth: 3; rescaleSize: 32 }
    readonly property color wallAccent: strongest(walls.colors) ?? "#6ea8f0"
    function ask(what) { if (News.asking) News.show(News.asking); else run(["qdbus6", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt." + what]); }
    // KDE's own panel comes in its place, with a button that brings this bar back
    function turnOff() { run([home + "/.local/bin/smoothbar-swap", "off"]); }
    signal settings(string page)
    function run(command) { Quickshell.execDetached(command); }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property alias clock: clock

    // Whoever plays; a paused player stays until another one starts
    property var player: null
    function choose() {
        const all = Mpris.players.values;
        player = all.find(p => p.isPlaying) ?? (all.includes(player) ? player : all.find(p => p.trackTitle) ?? null);
    }
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { root.choose(); }
            function onTrackTitleChanged() { root.choose(); }
        }
        onObjectAdded: Qt.callLater(root.choose)
        onObjectRemoved: Qt.callLater(root.choose)
    }
    readonly property int others: Mpris.players.values.filter(p => p.trackTitle).length
    function another() { const all = Mpris.players.values.filter(p => p.trackTitle); if (all.length) player = all[(all.indexOf(player) + 1) % all.length]; }
    // The window of an app comes to the front
    function front(id) {
        for (let i = 0; i < tasks.count; i++) if (idOf(tasks.data(tasks.index(i, 0), urlRole)).toLowerCase() === id.toLowerCase()) { tasks.requestActivate(tasks.makeModelIndex(i)); return true; }
        return false;
    }
    function toPlayer() { if (player && !(player.desktopEntry && front(player.desktopEntry)) && player.canRaise) player.raise(); }
    readonly property bool song: !!player?.trackTitle
    readonly property bool playing: player?.isPlaying ?? false
    // The one player of an app; with two of them nobody knows which window plays what
    function playerOf(url) {
        const app = idOf(url).toLowerCase();
        const all = Mpris.players.values.filter(p => (p.desktopEntry ?? "").toLowerCase() === app);
        return all.length === 1 ? all[0] : null;
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sound: Pipewire.defaultAudioSink?.audio ?? null
    readonly property string volumeIcon: { const v = sound?.volume ?? 0; return !sound || sound.muted || v === 0 ? "audio-volume-muted-symbolic" : v < 0.34 ? "audio-volume-low-symbolic" : v < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"; }
    function louder(by) { if (sound) sound.volume = Math.max(0, Math.min(1, sound.volume + by)); }
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isStream)
    PwObjectTracker { objects: root.streams }
    // speech-dispatcher keeps silent helpers open all the time
    readonly property var playersOfSound: streams.filter(n => n.isSink && !/^speech-dispatcher/.test(n.properties["application.name"] ?? n.name))
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    // Outputs of one sound card share a long beginning, which says nothing
    function outputName(node) {
        const name = n => n?.description || n?.nickname || n?.name || "", words = name(node).split(" "), others = outputs.filter(o => o !== node).map(o => name(o).split(" "));
        const shared = others.map(o => { let i = 0; while (i < words.length - 1 && words[i] === o[i]) i++; return i; }).filter(i => i > 2);
        const same = shared.length ? Math.min(...shared) : 0;
        return words.slice(same).join(" ");
    }
    // Apps that hear the microphone; those that only measure what is played do not count
    readonly property var listeners: streams.filter(n => !n.isSink && n.properties["stream.capture.sink"] !== "true" && n.properties["stream.monitor"] !== "true" && !/^cava$|peak detect/i.test((n.properties["application.name"] ?? "") + (n.properties["media.name"] ?? "")) && !/cava/.test(n.name)).map(n => n.properties["application.name"] || n.name)
    function wifiIcon(s) { return "network-wireless-connected-" + (s > 0.8 ? "100" : s > 0.6 ? "75" : s > 0.35 ? "50" : s > 0.1 ? "25" : "00") + "-symbolic"; }

    function trayName(i) { return i.tooltipTitle || i.title || i.id; }
    function onBar(i) { return cfg.trayPins === null || cfg.trayPins.includes(i.id); }
    function pinTray(i) { const all = cfg.trayPins ?? SystemTray.items.values.map(t => t.id); cfg.trayPins = all.includes(i.id) ? all.filter(t => t !== i.id) : all.concat([i.id]); }
    function trayPress(i, mouse, spot, bar) {
        if (mouse.button === Qt.MiddleButton) i.secondaryActivate();
        else if (mouse.button === Qt.LeftButton && !i.onlyMenu) i.activate();
        else if (i.hasMenu) { const p = spot.mapToItem(null, spot.width / 2, 0); bar.quiet(); i.display(bar, p.x, p.y); }
    }
    property int seen: 0        // How many bars are on screen; nothing moves for a bar that nobody sees
    // How loud five bands are, 0 to 1. 20 steps a second, as every step draws the whole window.
    property var levels: [0, 0, 0, 0, 0]
    Process {
        readonly property bool wanted: root.playing && root.seen > 0
        running: wanted && !deaf.running
        onExited: if (wanted) deaf.start()      // The sound system was not there (yet)
        command: ["cava", "-p", Quickshell.shellPath("cava.ini")]
        stdout: SplitParser { onRead: line => root.levels = line.split(";").slice(0, 5).map(n => Number(n) / 100) }
        onRunningChanged: if (!running) root.levels = [0, 0, 0, 0, 0]
    }
    Timer { id: deaf; interval: 5000 }

    // Every installed app; asked for at the start, as reading them takes a moment
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    // Apps, for the bar
    readonly property alias tasks: tasks
    TM.TasksModel {
        id: tasks
        launchInPlace: true
        separateLaunchers: false
        hideActivatedLaunchers: true
        sortMode: TM.TasksModel.SortManual
        groupMode: TM.TasksModel.GroupApplications
        groupInline: false
        filterHidden: false
    }
    function applyPins() {
        const want = cfg.pins;
        if (JSON.stringify(want) !== JSON.stringify(tasks.launcherList)) tasks.launcherList = want;
    }
    function savePins() { cfg.pins = tasks.launcherList; }
    readonly property int urlRole: TM.AbstractTasksModel.LauncherUrlWithoutIcon
    function idOf(url) { return String(url).replace(/^applications:/, "").replace(/^.*\//, "").replace(/\.desktop$/, ""); }

    // Every window by itself, for previews and to know what the bar covers
    readonly property alias windows: windows
    TM.TasksModel { id: windows; groupMode: TM.TasksModel.GroupDisabled; sortMode: TM.TasksModel.SortLastActivated; filterHidden: false }
    TM.VirtualDesktopInfo { id: desktops }
    property var places: []     // What is on this desktop, the last used first: { x, y, width, height, screen, full, url }
    property var stays: []      // Every window: { url, screen }
    function spotOf(r) { return r ? r.x + "," + r.y : ""; }
    function isGame(url) { const id = idOf(url); return /^steam_app_|^gamescope/.test(id) || (DesktopEntries.heuristicLookup(id)?.categories.includes("Game") ?? false); }
    function survey() {
        const all = [], every = [];
        for (let i = 0; i < boxes.count; i++) {
            const w = boxes.objectAt(i), g = w?.box;
            if (w && w.model.IsWindow) every.push({ url: String(w.model.LauncherUrlWithoutIcon ?? ""), screen: spotOf(w.model.ScreenGeometry) });
            if (w && g && !w.model.IsMinimized && w.model.IsWindow && (w.model.IsOnAllVirtualDesktops || (w.model.VirtualDesktops ?? []).includes(desktops.currentDesktop))) all.push({ x: g.x, y: g.y, width: g.width, height: g.height, screen: every[every.length - 1].screen, full: w.model.IsFullScreen === true, url: every[every.length - 1].url });
        }
        places = all;
        if (JSON.stringify(every) !== JSON.stringify(stays)) stays = every;
    }
    Instantiator {
        id: boxes
        model: windows
        delegate: QtObject {
            required property var model
            readonly property var box: model.Geometry
            readonly property var state: [model.IsMinimized, model.VirtualDesktops, model.IsFullScreen, model.IsActive, model.ScreenGeometry]
            onBoxChanged: Qt.callLater(root.survey)
            onStateChanged: Qt.callLater(root.survey)
        }
        onObjectAdded: Qt.callLater(root.survey)
        onObjectRemoved: Qt.callLater(root.survey)
    }
    Connections { target: desktops; function onCurrentDesktopChanged() { Qt.callLater(root.survey); } }
    function indexesOf(url) {
        const all = [];
        for (let i = 0; i < windows.count; i++) if (String(windows.data(windows.index(i, 0), TM.AbstractTasksModel.LauncherUrlWithoutIcon)) === String(url)) all.push(windows.index(i, 0));
        return all;
    }
    function endTask(url) {
        const pids = indexesOf(url).map(i => windows.data(i, TM.AbstractTasksModel.AppPid)).filter(p => p > 1);
        if (pids.length) run(["python3", "-I", Quickshell.shellPath("endtask.py")].concat([...new Set(pids)].map(String)));
    }

    function setIcon(url, file) {
        const all = Object.assign({}, cfg.icons);
        if (file) all[url] = file; else delete all[url];
        cfg.icons = all;
    }
    function pickIcon(url) { picker.url = url; picker.running = true; }
    Process {
        id: picker
        property string url
        command: ["kdialog", "--title", "Choose an icon", "--getopenfilename", root.home, "image/png image/svg+xml image/jpeg image/webp"]
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) root.setIcon(picker.url, "file://" + f); } }
    }

    readonly property string greeting: { const h = clock.hours; return (h >= 5 && h < 12 ? "Good morning" : h >= 12 && h < 18 ? "Good afternoon" : h >= 18 && h < 23 ? "Good evening" : "Good night") + (cfg.name ? ", " + cfg.name : ""); }
    readonly property var tabs: ["stash", "todo", "notes"].filter(t => !cfg.homeOff.includes(t))
    property string tab: "stash"        // Of Home: "stash", "todo", "notes"
    readonly property string openTab: tabs.includes(tab) ? tab : tabs[0] ?? ""

    // A window on its way to another place; Bar.haul fills it in. KWin knows the free part of its screens, so it does the moving.
    property var cargo: null
    function carry(uuid, at) {
        if (!/^\{?[0-9a-fA-F-]{36}\}?$/.test(uuid)) return;
        run(["sh", "-c", 'f=$(mktemp --suffix=.js) && cat "$1" - > "$f" <<E\ncarry("$2", $3, $4);\nE\nid=$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$f" smoothbar-carry) && qdbus6 org.kde.KWin "/Scripting/Script$id" org.kde.kwin.Script.run; qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript smoothbar-carry; rm -f "$f"', "sh", Quickshell.shellPath("carry.js"), uuid, String(Math.round(at.x)), String(Math.round(at.y))]);
    }

    // The one thing under the pointer
    property Item hot: null
}

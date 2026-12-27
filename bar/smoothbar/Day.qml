pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "words.js" as Words

// The day: timer, to-dos, own events, and what was dropped on the pill. Kept in one file.
Singleton {
    id: root
    readonly property alias kept: kept
    FileView {
        id: store
        path: Quickshell.env("SMOOTHBAR_DAY") || Smooth.state + "/smoothbar/day.json"
        printErrors: false
        blockLoading: true
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: kept
            property var todos: []      // { text, done }
            property var events: []     // { title, at } in ms
            property var stash: []      // { id, kind: "text" | "files" | "code", text, files, at, pinned }
            property real seen: 0       // Up to when Klipper's history was taken over
            property var timer: null    // { total, ends, paused, focus }; paused is what was left, in seconds
        }
    }

    readonly property string folder: Quickshell.env("SMOOTHBAR_DAY") ? Quickshell.env("SMOOTHBAR_DAY").replace(/[^/]*$/, "clips") : Smooth.state + "/smoothbar/clips"
    // A folder nobody else can look into, as copied text is private. The file was elsewhere before stage 4.
    Process {
        running: true
        command: ["sh", "-c", 'install -d -m700 "$1" "$1/clips"; [ -f "$1.json" ] && [ ! -e "$1/day.json" ] && mv "$1.json" "$1/day.json" && exit 9; exit 0', "sh", Smooth.state + "/smoothbar"]
        onExited: code => { if (code === 9) store.reload(); clips.running = Smooth.cfg.clipboard; }
    }
    property real now: Date.now()       // Every second while a timer runs, else every minute
    Connections { target: Smooth.clock; function onDateChanged() { root.now = Date.now(); } }
    readonly property var timer: kept.timer
    readonly property real left: !timer ? 0 : timer.paused ?? Math.max(0, (timer.ends - now) / 1000)
    readonly property bool focusing: !!timer?.focus
    Timer {
        running: !!root.timer && root.timer.paused === null
        interval: 1000; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (!root.timer || root.timer.ends > root.now) return;
            const focus = root.timer.focus;
            root.stop();
            News.say(focus ? "Focus is over" : "Time is up", focus ? "Take a short break" : "Your timer has ended", "chronometer");
            Smooth.run(["pw-play", "/usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga"]);
        }
    }
    function start(seconds, focus) { now = Date.now(); kept.timer = { total: seconds, ends: now + seconds * 1000, paused: null, focus: !!focus }; }
    function stop() { kept.timer = null; }
    function pause() {
        now = Date.now();
        const t = timer;
        kept.timer = Object.assign({}, t, t.paused === null ? { paused: Math.max(1, (t.ends - now) / 1000) } : { ends: now + t.paused * 1000, paused: null });
    }

    function addTodo(text) { text = text.trim(); if (text) kept.todos = [{ text: text, done: false }].concat(kept.todos); }
    function tick(i) { kept.todos = kept.todos.map((t, n) => n === i ? { text: t.text, done: !t.done } : t); }
    function dropTodo(i) { kept.todos = kept.todos.filter((t, n) => n !== i); }

    // Typed below the calendar: with a time it is an event, without one a to-do
    function add(text, day) {
        const e = Words.entry(text, new Date(), day);
        if (!e) return "";
        if (e.minutes === null) { addTodo(e.title); return "todo"; }
        const at = new Date(e.day.getFullYear(), e.day.getMonth(), e.day.getDate(), 0, e.minutes).getTime();
        kept.events = kept.events.concat([{ title: e.title, at: at }]).sort((a, b) => a.at - b.at);
        return "event";
    }
    function dropEvent(e) { kept.events = kept.events.filter(x => x.at !== e.at || x.title !== e.title); }
    // Whole days first; only events from online calendars have an end
    function agenda(day) { const from = Words.day(day).getTime(), to = Words.day(day, 1).getTime(); return kept.events.filter(e => e.at >= from && e.at < to).concat(online.filter(e => e.at < to && (e.end > from || e.at >= from))).sort((a, b) => !!b.all - !!a.all || a.at - b.at); }
    // Within the hour, until five minutes after it began
    readonly property var next: kept.events.concat(online).filter(e => !e.all && e.at > now - 300000 && e.at <= now + 3600000).sort((a, b) => a.at - b.at)[0] ?? null

    // Calendars from the web, asked every half hour. The addresses are private, so they are not on the command line.
    property var online: []         // { title, place, at, end, all }
    property var silent: []         // Addresses that did not answer
    readonly property string calendars: JSON.stringify(Smooth.cfg.calendars)
    onCalendarsChanged: if (asker.ran || calendars !== "[]") Qt.callLater(asker.ask)     // Once the process knows them too
    Component.onCompleted: if (calendars !== "[]") Qt.callLater(asker.ask)
    Timer { running: root.calendars !== "[]"; repeat: true; interval: 1800000; onTriggered: asker.ask() }
    Process {
        id: asker
        property bool ran: false; property bool again: false
        function ask() { ran = true; if (running) again = true; else running = true; }
        environment: ({ SMOOTHBAR_CALENDARS: root.calendars })
        command: ["python3", "-I", Quickshell.shellPath("calendars.py"), root.folder.replace(/clips$/, "calendars")]
        stdout: StdioCollector { onStreamFinished: { try { const all = JSON.parse(text); root.online = all.events; root.silent = all.failed; } catch (e) {} } }
        onExited: if (again) { again = false; Qt.callLater(ask); }
    }

    // Login codes are in no file unless they are pinned
    property var codes: []
    readonly property var stash: codes.concat(kept.stash).sort((a, b) => b.at - a.at)
    function put(all) { const loose = all.filter(i => i.kind === "code" && !i.pinned); kept.stash = all.filter(i => !loose.includes(i)); codes = loose; }
    // Returns it as it is kept. 60 pictures and 150 others stay, and those that were pinned.
    function keep(item) {
        const same = i => i.kind === item.kind && i.text === item.text && JSON.stringify(i.files) === JSON.stringify(item.files), old = stash.find(same);
        const it = Object.assign({ id: old?.id ?? Math.max(Date.now(), ...stash.map(i => i.id + 1)), at: Date.now(), pinned: !!old?.pinned }, item);
        const all = [it].concat(stash.filter(i => !same(i))), some = picture => all.filter(i => !i.pinned && (i.kind === "image") === picture).slice(picture ? 60 : 150);
        const gone = some(true).concat(some(false));
        drop(gone);
        put(all.filter(i => !gone.includes(i)));
        return it;
    }
    // Deletes only our own copies of pictures
    function drop(items) { const ours = items.filter(i => i.kind === "image").map(path).filter(p => p.startsWith(folder + "/") && !p.includes("/../")); if (ours.length) Smooth.run(["rm", "-f", "--"].concat(ours)); }
    function forget(id) { drop(stash.filter(i => i.id === id)); put(stash.filter(i => i.id !== id)); }
    function clear() { drop(stash.filter(i => !i.pinned)); put(stash.filter(i => i.pinned)); }
    function pin(id) { put(stash.map(i => i.id === id ? Object.assign({}, i, { pinned: !i.pinned }) : i)); }
    function path(item) { try { return decodeURIComponent(item.files[0].replace(/^file:\/\//, "")); } catch (e) { return ""; } }
    function mime(item) { return item.files.length ? { "text/uri-list": item.files.join("\r\n") + "\r\n" } : { "text/plain": item.text }; }
    function link(item) { const t = item?.kind === "text" ? item.text.trim() : ""; return /^https?:\/\/\S+$/.test(t) ? t : ""; }
    function colour(item) { const t = item?.kind === "text" ? item.text.trim() : ""; return /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(t) ? t : ""; }
    function title(item) {
        if (item.kind === "image") return item.shot ? "Screenshot" : "Picture";
        if (item.kind === "files") return path(item).replace(/\/$/, "").replace(/^.*\//, "") + (item.files.length > 1 ? "  +" + (item.files.length - 1) : "");
        return link(item) ? item.text.trim().replace(/^https?:\/\/(www\.)?/, "").replace(/\/$/, "") : item.text.slice(0, 300).trim().replace(/\s+/g, " ");
    }
    property real lent: 0       // When a picture went to the clipboard from here; Klipper then keeps it once more
    function copy(item) {
        if (item.kind === "image") lent = Date.now();
        if (item.kind === "image") Smooth.run(["sh", "-c", 'wl-copy -t image/png < "$1"', "sh", path(item)]);
        else if (item.kind === "files") Smooth.run(["wl-copy", "-t", "text/uri-list", "--", item.files.join("\r\n") + "\r\n"]);
        else Smooth.run(["wl-copy", "--", item.text]);
    }
    // Copies, waits until the window from before has the keyboard, and presses Ctrl+V there if KWin lets us
    function paste(item) { copy(item); keep(item); late.item = item; late.restart(); }
    Timer { id: late; property var item; interval: 350; onTriggered: { const M = Smooth.windows, on = M.activeTask; if (!on.valid) return paster.refused(); paster.command = [Quickshell.shellPath("paste")].concat(/konsole|yakuake|kitty|alacritty|foot|ghostty|terminal/i.test(Smooth.idOf(M.data(on, Smooth.urlRole))) ? ["shift"] : []); paster.running = true; } }
    Process { id: paster; function refused() { News.say("Copied", "Ctrl+V puts it where you want it", "edit-copy"); } onExited: code => { if (code) refused(); } }

    // KDE's Klipper watches the clipboard already. Its history is only read here, whenever it changes.
    FileView { path: (Quickshell.env("XDG_DATA_HOME") || Smooth.home + "/.local/share") + "/klipper/history3.sqlite-wal"; preload: false; printErrors: false; watchChanges: Smooth.cfg.clipboard; onFileChanged: soon.restart() }
    Timer { id: soon; interval: 250; onTriggered: { if (clips.running) restart(); else clips.running = Smooth.cfg.clipboard; } }
    Process {
        id: clips
        command: ["python3", "-I", Quickshell.shellPath("clips.py"), String(kept.seen), root.folder]
        stdout: StdioCollector { onStreamFinished: {
            let all;
            try { all = JSON.parse(text); } catch (e) { return; }
            for (const i of all) {
                kept.seen = Math.max(kept.seen, i.seen);
                if (i.kind === "image" && Math.abs(i.at - lent) < 5000) { drop([i]); continue; }
                if (i.kind !== "text" || !stash.some(s => s.kind === "code" && s.text === i.text)) root.keep({ kind: i.kind, text: i.text, files: i.files, at: i.at });
            }
        } }
    }
}

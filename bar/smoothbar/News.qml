pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "words.js" as Words

// What just happened: notifications, login codes, volume, brightness, keyboard language
Singleton {
    id: root
    property var toast: null    // { id, app, entry, icon, title, body, at, acts, from }
    property var code: null     // { digits, copied }
    property var flash: null    // { icon, value } or { icon, text }
    property var notes: []      // Newest first
    readonly property bool quiet: Day.focusing || Smooth.cfg.quiet

    property bool hushed: false     // Quick settings show the levels themselves
    function look(what) { if (hushed) return; flash = what; flashEnd.restart(); }
    Timer { id: flashEnd; interval: 1500; onTriggered: root.flash = null }
    Timer { id: toastEnd; interval: 6000; onTriggered: root.toast = null }
    Timer { id: codeEnd; interval: 45000; onTriggered: root.code = null }
    property bool resting: false        // The pointer is on the pill, so nothing goes away
    onRestingChanged: if (resting) { toastEnd.stop(); codeEnd.stop(); } else { if (toast && toast !== asking) { toastEnd.interval = 2500; toastEnd.restart(); } if (code) codeEnd.restart(); }
    function show(note) {
        if (asking && note !== asking) return;
        toast = note;
        toastEnd.interval = Smooth.cfg.seconds * 1000;
        if (note === asking) toastEnd.stop(); else if (!resting) toastEnd.restart();
    }
    // Something of our own, which no list keeps
    function say(title, body, icon) { show({ id: "", app: "Smooth", entry: "", icon: icon, title: title, body: body, at: Date.now() }); }

    property var lately: ({})
    function arrived(note) {
        // Some apps say the same thing twice
        const key = note.app + "\n" + note.title + "\n" + note.body;
        if (note.at - (lately[key] ?? 0) < 4000) return note.from?.dismiss();
        const fresh = { [key]: note.at };
        for (const k in lately) if (note.at - lately[k] < 4000) fresh[k] = fresh[k] ?? lately[k];
        lately = fresh;
        const all = [note].concat(notes);
        notes = all.slice(0, 50);
        for (const old of all.slice(50)) old.from?.dismiss();
        if (note.entry === "org.kde.kwin" && note.body.includes("•") && note.acts.length) {
            const names = note.body.split("\n").filter(l => l.trim().startsWith("•")).map(l => l.replace("•", "").trim());
            asking = Object.assign(note, { title: names.join(", ") + " did not close", body: "Signing out by itself in 2 minutes" });
            return show(note);
        }
        const digits = Smooth.cfg.codes && Words.code(note.title + "\n" + note.body);
        if (digits) {
            code = { digits: digits, copied: false };
            codeEnd.restart();
            Day.keep({ kind: "code", text: digits, files: [], from: note.app });
        } else if (!quiet && Smooth.cfg.inPill && !isMuted(note)) show(note);
    }
    Connections { target: Smooth.cfg; function onInPillChanged() { if (!Smooth.cfg.inPill) root.toast = null; } }
    // KDE asks before it signs out while an app stays open, and goes on by itself after 2 minutes. It stays in the pill until then.
    property var asking: null
    function whose(note) { return note.entry || note.app; }
    function isMuted(note) { return Smooth.cfg.muted.includes(whose(note)); }
    function mute(note) { const w = whose(note); Smooth.cfg.muted = isMuted(note) ? Smooth.cfg.muted.filter(m => m !== w) : Smooth.cfg.muted.concat([w]); }
    // From the list and the pill; the app is told, but KDE's question goes on waiting in the list
    function dismiss(note) {
        if (toast?.id === note.id) toast = null;
        if (note === asking) return;
        gone(note.id);
        note.from?.dismiss();
    }
    function gone(id) {
        if (asking?.id === id) asking = null;
        if (toast?.id === id) toast = null;
        if (notes.some(n => n.id === id)) notes = notes.filter(n => n.id !== id);
    }
    function press(note, act) { note.from?.actions.find(a => a.identifier === act.id)?.invoke(); if (!note.from?.resident) gone(note.id); }
    function clear() { for (const n of notes) if (n !== asking) n.from?.dismiss(); notes = asking ? [asking] : []; toast = asking; }
    // The app shows what it is about; one that cannot is only brought forward
    function open(note) {
        if (note === asking) return;
        const own = note.from?.actions.find(a => a.identifier === "default");
        if (own) return press(note, { id: "default" });
        dismiss(note);
        if (!Smooth.front(note.entry || note.app)) DesktopEntries.byId(note.entry)?.execute();
    }
    function copyCode() { Smooth.run(["wl-copy", "--", code.digits]); code = { digits: code.digits, copied: true }; codeEnd.interval = 1500; codeEnd.restart(); }

    // This is the desktop's notification server; while another one runs, it waits for that to leave
    NotificationServer {
        keepOnReload: false
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            const id = "n" + Date.now() + "-" + n.id, make = () => ({ id: id, app: n.appName, entry: n.desktopEntry, icon: n.image || n.appIcon || root.iconOf(n.desktopEntry) || "preferences-desktop-notification", title: n.summary || n.appName, body: root.plain(n.body), at: Date.now(),
                acts: n.actions.filter(a => a.identifier !== "default" && a.text).slice(0, 3).map(a => ({ id: a.identifier, text: a.text })), from: n });
            n.closed.connect(() => root.gone(id));
            // An app may change what it said, such as how far a copy is
            const again = () => Qt.callLater(root.changed, id, make);
            n.summaryChanged.connect(again);
            n.bodyChanged.connect(again);
            root.arrived(make());
        }
    }
    function changed(id, make) {
        const old = notes.find(n => n.id === id);
        if (!old?.from) return;
        const now = Object.assign(make(), { at: old.at });
        notes = notes.map(n => n.id === id ? now : n);
        if (asking?.id === id) asking = now;
        if (toast?.id === id) toast = now;
    }
    // Kept for after a restart, without their buttons
    onNotesChanged: if (saved.loaded) keep.restart()
    Timer { id: keep; interval: 1000; onTriggered: saved.setText(JSON.stringify(root.notes.map(n => Object.assign({}, n, { from: undefined, acts: [], icon: n.icon.startsWith("image:") ? root.iconOf(n.entry) : n.icon })))) }
    FileView {
        id: saved
        property bool loaded: false
        path: (Quickshell.env("SMOOTHBAR_DAY") ? Quickshell.env("SMOOTHBAR_DAY") + "-" : Smooth.state + "/smoothbar/") + "notes.json"
        printErrors: false
        onLoaded: { try { const old = JSON.parse(text()); root.notes = root.notes.concat(old.filter(n => !root.notes.some(m => m.id === n.id))).slice(0, 50); } catch (e) { console.warn("notes.json:", e.message); } loaded = true; }
        onLoadFailed: loaded = true
    }
    function plain(body) { return String(body ?? "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim(); }
    function iconOf(entry) { return entry ? DesktopEntries.byId(entry)?.icon ?? "" : ""; }

    // Listens on the session bus; it only reads
    property int brightest: 10000
    property var layouts: []
    Process {
        running: true
        command: ["busctl", "--user", "monitor", "--json=short",
            "--match=type='signal',path_namespace='/org/kde/ScreenBrightness'",
            "--match=type='signal',interface='org.kde.KeyboardLayouts',member='layoutChanged'"]
        stdout: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                const d = m.payload?.data;
                if (m.member === "PropertiesChanged") {
                    const v = d[1]?.Brightness?.data;
                    if (v !== undefined) root.bright = v / root.brightest;
                    if (v !== undefined) root.look({ icon: "brightness-high-symbolic", value: v / root.brightest });
                } else if (m.member === "layoutChanged" && root.layouts[d[0]]) root.look({ icon: "input-keyboard-symbolic", text: root.layouts[d[0]] });
            }
        }
    }
    Process {
        running: true
        command: ["busctl", "--user", "--json=short", "get-property", "org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/display0", "org.kde.ScreenBrightness.Display", "MaxBrightness"]
        stdout: StdioCollector { onStreamFinished: { try { root.brightest = JSON.parse(text).data || 10000; now.running = true; } catch (e) {} } }
    }
    Process {
        running: true
        command: ["busctl", "--user", "--json=short", "call", "org.kde.keyboard", "/Layouts", "org.kde.KeyboardLayouts", "getLayoutsList"]
        stdout: StdioCollector { onStreamFinished: { try { root.layouts = JSON.parse(text).data[0].map(l => l[2]); } catch (e) {} } }
    }

    property real bright: -1        // 0 to 1, or -1 without a screen that can be dimmed
    Process {
        id: now
        command: ["busctl", "--user", "--json=short", "get-property", "org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/display0", "org.kde.ScreenBrightness.Display", "Brightness"]
        stdout: StdioCollector { onStreamFinished: { try { root.bright = JSON.parse(text).data / root.brightest; } catch (e) {} } }
    }
    function setBright(to) { bright = Math.max(0.01, to); send.start(); }
    Timer { id: send; interval: 50; onTriggered: Smooth.run(["busctl", "--user", "call", "org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/display0", "org.kde.ScreenBrightness.Display", "SetBrightness", "iu", String(Math.round(root.bright * root.brightest)), "0"]) }

    // Any change of the volume, whoever makes it; not the one at the start
    readonly property var sound: Smooth.sound
    property string was: ""
    readonly property string heard: sound ? Math.round(sound.volume * 100) + "/" + sound.muted : ""
    onSoundChanged: was = ""
    onHeardChanged: {
        if (was && heard && was !== heard) look({ icon: Smooth.volumeIcon, value: sound.muted ? 0 : sound.volume });
        settle.restart();
        if (was) was = heard;
    }
    Timer { id: settle; interval: 500; onTriggered: root.was = root.heard }
}

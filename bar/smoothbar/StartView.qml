import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as TM
import "find.js" as Find
import "words.js" as Words

// Start and search are one panel: typing turns the first into the second
Item {
    id: root
    property var bar; property var pop
    property var what: null
    readonly property string query: field.text.trim()
    readonly property bool searching: query !== ""
    readonly property var apps: Smooth.apps
    readonly property var pins: (Smooth.cfg.startPins ?? Smooth.tasks.launcherList.map(Smooth.idOf)).map(i => apps.find(a => a.id === i)).filter(a => a)
    property var recent: []
    property var files: []
    property int at: 0
    readonly property var hits: searching ? find(query).concat(files).sort((a, b) => b.score - a.score || a.title.length - b.title.length).slice(0, 7) : []
    readonly property var hit: hits[Math.min(at, hits.length - 1)] ?? null
    implicitWidth: searching ? Math.min(800, bar.wide - 24) : 640
    implicitHeight: searching ? 18 + 48 + 12 + Math.max(350, 198 + 34 * 5) + 12 + 20 + 18 : Math.min(18 + 48 + 12 + 30 + Math.max(1, Math.min(3, Math.ceil(pins.length / 6))) * 92 + (recent.length ? 34 + Math.ceil(recent.length / 2) * 48 : 0) + 34 + 220 + 50 + 18, bar.tall - 80)
    onQueryChanged: { at = 0; files = []; seek.running = false; if (query.length > 1 && Smooth.cfg.files) wait.restart(); else wait.stop(); }
    Component.onCompleted: field.input.forceActiveFocus()
    onActiveFocusChanged: if (activeFocus) field.input.forceActiveFocus()
    function report() { return { hits: hits.map(h => [h.title, h.kind]), at: at, pins: pins.map(a => a.id), apps: apps.length, recent: recent.length, more: (hit?.more ?? []).map(m => m.text), list: listing.spots() }; }

    function done(run) { pop.close(); run(); }
    function launch(id) { Smooth.run(["kstart", "--application", id]); }
    function open(url) { Smooth.run(["xdg-open", url]); }
    function icon(app) { return Smooth.cfg.icons["applications:" + app.id + ".desktop"] ?? app.icon; }
    function appMenu(app) {
        const id = app.id, url = "applications:" + id + ".desktop", T = Smooth.tasks, mine = pins.map(a => a.id), onBar = T.launcherPosition(url) >= 0;
        return [
            mine.includes(id) ? { text: "Unpin from Start", icon: "window-unpin-symbolic", run: () => Smooth.cfg.startPins = mine.filter(i => i !== id) } : { text: "Pin to Start", icon: "window-pin-symbolic", run: () => Smooth.cfg.startPins = mine.concat([id]) },
            onBar ? { text: "Unpin from the bar", icon: "window-unpin-symbolic", run: () => { T.requestRemoveLauncher(url); Smooth.savePins(); } } : { text: "Pin to the bar", icon: "window-pin-symbolic", run: () => { T.requestAddLauncher(url); Smooth.savePins(); } },
            { text: "Uninstall in Discover…", icon: "edit-delete-symbolic", danger: true, run: () => Smooth.run(["plasma-discover", "--application", "appstream://" + id + ".desktop"]) }
        ];
    }
    function fileMenu(path) {
        return [{ text: "Show in folder", icon: "folder-symbolic", run: () => Smooth.run(["dolphin", "--select", path]) }, { text: "Copy the path", icon: "edit-copy-symbolic", run: () => Smooth.run(["wl-copy", "--", path]) }];
    }

    readonly property var commands: [
        ["Lock", "system-lock-screen-symbolic", () => Smooth.run(["loginctl", "lock-session"])], ["Sleep", "system-suspend-symbolic", () => Smooth.run(["systemctl", "suspend"])],
        ["Restart", "system-reboot-symbolic", () => Smooth.ask("promptReboot")], ["Shut down", "system-shutdown-symbolic", () => Smooth.ask("promptShutDown")], ["Sign out", "system-log-out-symbolic", () => Smooth.ask("promptLogout")],
        ["Focus", "chronometer-symbolic", () => Day.start(Smooth.cfg.focusMinutes * 60, true)], ["Quick settings", "configure-symbolic", () => bar.quick()],
        ["Screenshot", "camera-photo-symbolic", () => Shots.take()], ["Clipboard", "edit-paste-symbolic", () => bar.clips()], ["Colour picker", "color-picker-symbolic", () => Shots.colour()], ["Task manager", "utilities-system-monitor-symbolic", () => Smooth.run(["plasma-systemmonitor"])]
    ]
    readonly property var pages: [["Display", "kscreen", "video-display"], ["Sound", "pulseaudio", "audio-card"], ["Bluetooth", "bluetooth", "preferences-system-bluetooth"], ["Wi-Fi and network", "networkmanagement", "preferences-system-network"],
        ["Wallpaper", "wallpaper", "preferences-desktop-wallpaper"], ["Colours", "colors", "preferences-desktop-color"], ["Default apps", "componentchooser", "preferences-desktop-default-applications"], ["Startup apps", "autostart", "system-run"],
        ["Updates", "updates", "system-software-update"], ["Power and sleep", "powerdevilprofilesconfig", "preferences-system-power-management"], ["Mouse", "mouse", "input-mouse"], ["Touchpad", "touchpad", "input-touchpad"], ["Keyboard", "keyboard", "input-keyboard"],
        ["Shortcuts", "keys", "preferences-desktop-keyboard-shortcut"], ["Language and region", "regionandlang", "preferences-desktop-locale"], ["Date and time", "clock", "preferences-system-time"], ["Printers", "printer_manager", "printer"],
        ["Users", "users", "system-users"], ["Screen locking", "screenlocker", "preferences-desktop-user-password"], ["Night light", "nightlight", "redshift-status-on"], ["Notifications", "notifications", "preferences-desktop-notification"], ["Accessibility", "access", "preferences-desktop-accessibility"], ["Fonts", "fonts", "preferences-desktop-font"], ["About this computer", "about-distro", "help-about"]]

    function find(q) {
        const all = [], add = (score, title, sub, icon, kind, run, more) => { if (score > 0) all.push({ score: score, title: title, sub: sub, icon: icon, kind: kind, run: run, more: more ?? [] }); };
        const sum = Find.sum(q, Qt.locale().decimalPoint === ","), site = Find.shortcut(q), url = Find.address(q), wait = /^timer\s+(.+)$/i.exec(q), seconds = wait ? Words.duration(wait[1]) : 0;
        if (sum) add(1000, sum, q, "accessories-calculator", "Copy the result", () => Smooth.run(["wl-copy", "--", sum]));
        if (seconds) add(990, "Timer " + Words.countdown(seconds), "", "chronometer", "Command", () => Day.start(seconds));
        if (site) add(950, site.name, "", "internet-web-browser", "Web", () => open(site.url));
        if (url) add(940, q, "Open in the browser", "internet-web-browser", "Web", () => open(url));
        const near = new Set(Smooth.tasks.launcherList.map(Smooth.idOf));
        for (let i = 0; i < Smooth.windows.count; i++) {
            const row = Smooth.windows.index(i, 0), title = Smooth.windows.data(row, Qt.DisplayRole) ?? "", id = Smooth.idOf(Smooth.windows.data(row, TM.AbstractTasksModel.LauncherUrlWithoutIcon));
            near.add(id);
            const s = q.length > 2 ? Find.score(q, title) : 0;
            if (s > 100) { const at = Smooth.windows.makePersistentModelIndex(i); add(s - 70, title, DesktopEntries.byId(id)?.name ?? "", DesktopEntries.byId(id)?.icon ?? "window", "Open window", () => Smooth.windows.requestActivate(at)); }
        }
        for (const a of apps) {
            const s = Math.max(Find.score(q, a.name), Find.score(q, a.genericName ?? "") - 150);
            if (s > 0) add(s + (near.has(a.id) ? 25 : 0), a.name, a.genericName === a.name ? "" : a.genericName ?? "", icon(a), "App", () => launch(a.id), appMenu(a));
        }
        for (const c of commands) add(Find.score(q, c[0]) - 30, c[0], "", c[1], "Command", c[2]);
        for (const p of pages) add(Find.score(q, p[0]) - 45, p[0], "System Settings", p[2], "Settings", () => Smooth.run(["systemsettings", "kcm_" + p[1]]));
        add(40, q, "Search with " + Smooth.cfg.engine, "internet-web-browser", "Web", () => open((Find.ENGINES[Smooth.cfg.engine] ?? Find.ENGINES.Google) + encodeURIComponent(q)));
        return all;
    }
    // shortcut: walks the home folder, six levels deep and without hidden files; use KDE's index if it is ever turned on
    Timer { id: wait; interval: 120; onTriggered: { seek.found = []; seek.command = ["timeout", "3", "find", Smooth.home, "-mindepth", "1", "-maxdepth", "6", "(", "-name", ".*", "-o", "-name", "node_modules", ")", "-prune", "-o", "-iname", "*" + root.query.replace(/[\\*?\[\]]/g, "\\$&") + "*", "-printf", "%y%p\\n"]; seek.running = true; } }
    Process {
        id: seek
        property var found: []
        stdout: SplitParser { onRead: line => {
            const path = line.slice(1), name = path.replace(/^.*\//, "");
            if (!seek.running || seek.found.length >= 5) return;
            seek.found = seek.found.concat([{ score: 60, title: name, sub: path.slice(0, -name.length - 1).replace(Smooth.home, "~"), icon: line[0] === "d" ? "folder" : root.look(name, path), kind: line[0] === "d" ? "Folder" : "File", run: () => root.open(path), more: root.fileMenu(path) }]);
            root.files = seek.found;
            if (seek.found.length === 5) seek.running = false;
        } }
    }
    function look(name, path) {
        const end = name.replace(/^.*\./, "").toLowerCase();
        if (/^(png|jpe?g|webp|gif|bmp|svg)$/.test(end)) return path;
        return ({ pdf: "application-pdf", zip: "application-zip", gz: "application-gzip", mp3: "audio-x-generic", flac: "audio-x-generic", ogg: "audio-x-generic", mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", docx: "x-office-document", odt: "x-office-document", xlsx: "x-office-spreadsheet", ods: "x-office-spreadsheet", pptx: "x-office-presentation", odp: "x-office-presentation", html: "text-html" })[end] ?? "text-x-generic";
    }
    FileView {
        path: (Quickshell.env("XDG_DATA_HOME") || Smooth.home + "/.local/share") + "/recently-used.xbel"
        printErrors: false
        onLoaded: {
            let all = [];
            const mark = /<bookmark href="file:\/\/([^"]+)"[^>]*?visited="([^"]+)"/g, whole = text();
            for (let m; (m = mark.exec(whole));) all.push(m);
            all = all.sort((a, b) => b[2] < a[2] ? -1 : 1).slice(0, 12);
            const paths = []; for (const m of all) { try { paths.push(decodeURIComponent(m[1].replace(/&amp;/g, "&").replace(/&apos;/g, "'").replace(/&quot;/g, "\""))); } catch (e) {} }
            if (paths.length) { there.command = ["sh", "-c", 'for f; do [ -f "$f" ] && printf "%s\\n" "$f"; done; true', "sh"].concat(paths); there.running = true; }
        }
    }
    Process { id: there; stdout: StdioCollector { onStreamFinished: root.recent = !Smooth.cfg.recent ? [] : text.split("\n").filter(l => l).slice(0, 6) } }

    Field {
        id: field
        x: 18; y: 18; width: parent.width - 36; height: 48
        icon: "search-symbolic"; hint: "Search apps, files and the web"
        input.font.pixelSize: 15
        onDone: if (root.hit) root.done(root.hit.run)
        input.Keys.onPressed: event => {
            const n = root.hits.length;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.pop.close();
            else if (n && event.key === Qt.Key_Down) root.at = (root.at + 1) % n;
            else if (n && event.key === Qt.Key_Up) root.at = (root.at + n - 1) % n;
            else event.accepted = false;
        }
    }

    component Heading: Label { x: 6; height: 32; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold; color: Smooth.dim }
    component Tile: Spot {
        required property var modelData
        name: modelData.name
        width: 100; height: 92
        onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.menu(this, root.appMenu(modelData)) : root.done(() => root.launch(modelData.id))
        Picture { anchors.horizontalCenter: parent.horizontalCenter; y: 14; size: 40; source: root.icon(parent.modelData) }
        Label { x: 3; y: 59; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 12; text: parent.name }
    }
    Flickable {
        id: listing
        visible: !root.searching
        anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 78; bottomMargin: 66 }
        contentHeight: listed.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        function spots() { if (!visible) return []; const all = []; for (const g of Smooth.cfg.allApps ? [pinned, every] : [pinned]) for (const c of g.children) if (c.name) { const p = c.mapToItem(null, 50, 40); all.push([c.name, Math.round(p.x), Math.round(p.y)]); } return all.concat([[power.name, ...middle(power)], [lock.name, ...middle(lock)]]); }
        function middle(i) { const p = i.mapToItem(null, i.width / 2, i.height / 2); return [Math.round(p.x), Math.round(p.y)]; }
        Column {
            id: listed
            width: parent.width
            Heading { text: "Pinned" }
            Label { visible: !root.pins.length; x: 6; height: 92; text: "Right-click an app to pin it here"; color: Smooth.dim }
            Grid { id: pinned; columns: 6; Repeater { model: root.pins; Tile {} } }
            Heading { visible: root.recent.length > 0; text: "Recent" }
            Grid {
                columns: 2; spacing: 4
                Repeater {
                    model: root.recent
                    Spot {
                        required property string modelData
                        name: modelData.replace(/^.*\//, "")
                        width: 300; height: 44
                        onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.menu(this, root.fileMenu(modelData)) : root.done(() => root.open(modelData))
                        Picture { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 26; source: root.look(parent.name, parent.modelData) }
                        Label { x: 44; width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; text: parent.name }
                    }
                }
            }
            Heading { visible: Smooth.cfg.allApps; text: "All apps" }
            Grid { id: every; visible: Smooth.cfg.allApps; columns: 6; Repeater { model: root.apps; Tile {} } }
        }
    }
    Item {
        visible: !root.searching
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 }
        height: 40
        Spot {
            name: "Account settings"; width: who.width + 58; height: 38
            onClicked: root.done(() => Smooth.run(["systemsettings", "kcm_users"]))
            Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; radius: 15; color: Smooth.leaf; Label { anchors.centerIn: parent; text: who.text[0]; color: Smooth.accentInk; font.weight: Font.DemiBold } }
            Label { id: who; x: 44; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; text: { const u = Quickshell.env("USER") || "User"; return u[0].toUpperCase() + u.slice(1); } }
        }
        Row {
            anchors.right: parent.right; y: 2
            component Tool: Spot { property string icon; width: 36; height: 36; Glyph { anchors.centerIn: parent; size: 16; source: parent.icon; color: Smooth.dim } }
            Tool { name: "System Settings"; icon: "configure-symbolic"; onClicked: root.done(() => Smooth.run(["systemsettings"])) }
            Tool { id: lock; name: "Lock"; icon: "system-lock-screen-symbolic"; onClicked: root.done(root.commands[0][2]) }
            Tool { id: power; name: "Power"; icon: "system-shutdown-symbolic"; onClicked: root.bar.powerMenu(power) }
        }
    }

    Item {
        visible: root.searching
        anchors { fill: parent; margins: 18; topMargin: 78 }
        Column {
            id: results
            width: parent.width * 0.6 - 14
            Repeater {
                model: root.hits
                Spot {
                    id: line
                    required property var modelData
                    required property int index
                    name: modelData.title + ". " + modelData.kind
                    width: results.width; height: 50
                    onClicked: mouse => { if (mouse.button !== Qt.RightButton) root.done(modelData.run); else { root.at = index; if (modelData.more.length) root.bar.menu(line, modelData.more); } }
                    Rectangle { visible: line.index === root.at; anchors { fill: parent; topMargin: 1.5; bottomMargin: 1.5 } radius: 13; color: Qt.alpha(Smooth.accent, 0.18); border.color: Smooth.accent; border.width: 1.5 }
                    Picture { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 28; source: line.modelData.icon }
                    Label { x: 50; y: line.modelData.sub ? 7 : 16; width: parent.width - 70 - kind.width; text: line.modelData.title; font.weight: Font.DemiBold }
                    Label { x: 50; y: 26; width: parent.width - 70 - kind.width; text: line.modelData.sub; font.pixelSize: 11; color: Smooth.dim }
                    Label { id: kind; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: line.modelData.kind; font.pixelSize: 11; color: Smooth.dim }
                }
            }
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; bottomMargin: 32 }
            width: parent.width * 0.4; radius: 18; color: Smooth.card
            Column {
                anchors { fill: parent; margins: 14; topMargin: 18 }
                spacing: 2
                Picture { anchors.horizontalCenter: parent.horizontalCenter; size: 58; source: root.hit?.icon ?? "" }
                Item { width: 1; height: 8 }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.hit?.title ?? ""; font.pixelSize: 16; font.weight: Font.DemiBold }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.hit?.sub || root.hit?.kind || ""; font.pixelSize: 12; color: Smooth.dim }
                Item { width: 1; height: 10 }
                Button { strong: true; name: root.hit?.kind === "Copy the result" ? "Copy" : "Open"; width: parent.width; onClicked: root.done(root.hit.run) }
                Repeater {
                    model: root.hit?.more ?? []
                    Spot {
                        required property var modelData
                        name: modelData.text
                        width: parent.width; height: 34
                        onClicked: root.done(modelData.run)
                        Glyph { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 14; source: parent.modelData.icon; color: parent.modelData.danger ? Smooth.bad : Smooth.dim }
                        Label { x: 36; width: parent.width - 42; anchors.verticalCenter: parent.verticalCenter; text: parent.name; color: parent.modelData.danger ? Smooth.bad : Smooth.ink }
                    }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom
            spacing: 7
            Repeater {
                model: ["Enter", "Open", "↑ ↓", "Choose", "Esc", "Close"]
                Rectangle { required property string modelData; required property int index; width: word.width + (index % 2 ? 11 : 12); height: 20; radius: 6; color: index % 2 ? "transparent" : Smooth.veil(0.12); Label { id: word; anchors.verticalCenter: parent.verticalCenter; x: parent.index % 2 ? 0 : 6; text: parent.modelData; font.pixelSize: 11; color: parent.index % 2 ? Smooth.dim : Smooth.dim } }
            }
        }
    }
}

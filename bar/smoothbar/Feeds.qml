pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "feeds.js" as Read

// Weather, GitHub's calendar and screen time
Singleton {
    id: root
    property var weather: null
    property var days: ({})         // GitHub: { "2026-12-24": { level, count } }
    readonly property string user: /^[A-Za-z0-9-]{1,39}$/.test(Smooth.cfg.githubUser) ? Smooth.cfg.githubUser : ""
    readonly property var town: Smooth.cfg.town     // { name, lat, lon }
    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function ago(n) { const d = new Date(Smooth.clock.date); d.setHours(12); d.setDate(d.getDate() - n); return d; }

    // Nothing is asked of either page until the name or the town is filled in; an old answer stays when a new one fails
    function get(url, take, fail) {
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => { if (r.readyState !== XMLHttpRequest.DONE) return; if (r.status === 200) take(r.responseText); else fail?.(); };
        r.open("GET", url); r.send();
    }
    function askGithub() {
        const u = user;
        if (u && Smooth.cfg.order.includes("github")) get("https://github.com/users/" + u + "/contributions", t => { if (u === root.user) root.days = Read.contributions(t); });
    }
    function askWeather() {
        const t = town;
        if (t) get("https://api.open-meteo.com/v1/forecast?latitude=" + Number(t.lat).toFixed(3) + "&longitude=" + Number(t.lon).toFixed(3) + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=7",
            text => { if (t === root.town) root.weather = Read.weather(text) ?? root.weather; });
    }
    readonly property bool wantsGithub: Smooth.cfg.order.includes("github")
    onUserChanged: { days = {}; askGithub(); }
    onWantsGithubChanged: askGithub()
    onTownChanged: { weather = null; askWeather(); }
    Timer { running: root.user !== "" || !!root.town; repeat: true; interval: 1800000; onTriggered: { root.askGithub(); root.askWeather(); } }
    function contributed(n) { let sum = 0; for (let i = 0; i < n; i++) sum += days[key(ago(i))]?.count ?? 0; return sum; }
    readonly property int streak: { let i = days[key(ago(0))]?.count ? 0 : 1, n = 0; while (days[key(ago(i))]?.count) { i++; n++; } return n; }  // Today does not end it until it is over
    function degrees(t) { return Math.round(Smooth.cfg.fahrenheit ? t * 1.8 + 32 : t) + "°"; }
    property var towns: []
    property string townNote: ""
    function findTown(name) {
        towns = []; townNote = "";
        if (!name) return;
        townNote = "Searching…";
        get("https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&name=" + encodeURIComponent(name), t => { root.towns = Read.towns(t); root.townNote = root.towns.length ? "" : "No town of that name"; }, () => root.townNote = "Open-Meteo did not answer. Try again in a moment.");
    }

    // AI limits, which limits.py collects. Claude Code tells its status line, which is claude-line.py once it is switched on in the settings.
    property bool connected: false
    property string trouble: ""
    property var plans: []          // { id, name, maker, seen, spare, windows: [{ label, length, used, resets }] }
    property var own: []            // How many accounts each source of one's own has
    property var t3: null           // How many T3 Code knows, or null without it
    readonly property var accounts: { Smooth.clock.date; const seats = Read.seats(plans, Smooth.cfg.aiSeats); return plans.map((p, i) => Object.assign({}, p, { seat: seats[i], limits: p.windows.map(w => Read.limit(w, Date.now() / 1000)) })); }
    readonly property var paneled: accounts.filter(p => p.seat !== "hidden")
    readonly property var onBar: accounts.filter(p => p.seat === "bar").map(p => Object.assign({ name: p.name }, Read.main(p.limits, Smooth.cfg.aiWhich)))
    readonly property string barWords: onBar.length ? (Smooth.cfg.aiUsed ? "" : "Left: ") + onBar.map(w => w.name + " " + Math.round(shown(w) * 100) + "%").join(", ") : ""
    function seat(id, where) { Smooth.cfg.aiSeats = Object.assign({}, Smooth.cfg.aiSeats, { [id]: where }); }
    readonly property bool wantsLimits: Smooth.cfg.order.includes("ai")
    readonly property string sources: JSON.stringify([Smooth.cfg.aiOwn, Smooth.cfg.codex, Smooth.cfg.t3])
    onSourcesChanged: Qt.callLater(collector.ask)
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: root.wantsLimits ? 60000 : 600000; onTriggered: collector.ask() }
    Process {
        id: collector
        property bool again: false
        function ask() { if (running) again = true; else running = true; }
        command: ["python3", "-I", Quickshell.shellPath("limits.py"), Smooth.state + "/smoothbar/claude.json"].concat(JSON.parse(root.sources).map(s => JSON.stringify(s)))
        stdout: StdioCollector { onStreamFinished: { try { const all = JSON.parse(text); root.own = all.own; root.t3 = all.t3; if (JSON.stringify(all.plans) !== JSON.stringify(root.plans)) root.plans = all.plans; } catch (e) {} } }
        onExited: if (again) { again = false; Qt.callLater(ask); }
    }
    property string ownNote: ""
    function addOwn(text) {
        const s = text.replace(/^file:\/\//, "").replace(/^~(?=\/)/, Smooth.home);
        ownNote = s === "" || /^https:\/\//.test(s) || s.startsWith("/") ? "" : "Enter a whole path, or an address that starts with https://";
        if (s && !ownNote && !Smooth.cfg.aiOwn.includes(s)) Smooth.cfg.aiOwn = Smooth.cfg.aiOwn.concat([s]);
    }
    function shown(w) { return (Smooth.cfg.aiUsed ? w.used : 100 - w.used) / 100; }
    readonly property string claude: (Quickshell.env("CLAUDE_CONFIG_DIR") || Smooth.home + "/.claude") + "/settings.json"
    FileView {
        id: line
        path: root.claude
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.connected = String(JSON.parse(text()).statusLine?.command ?? "").includes("claude-line.py"); } catch (e) { root.connected = false; } }
        onLoadFailed: root.connected = false
    }
    function connect(on) { trouble = ""; linker.command = ["python3", "-I", Quickshell.shellPath("claude-line.py"), on ? "on" : "off"]; linker.running = true; if (on !== Smooth.cfg.order.includes("ai")) Smooth.flipExtra("ai"); }
    Process { id: linker; stderr: StdioCollector { onStreamFinished: root.trouble = text.trim() } onExited: { line.reload(); numbers.reload(); collector.ask(); } }
    FileView { id: numbers; path: Smooth.state + "/smoothbar/claude.json"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: collector.ask() }
    // Sessions in the desktop app or on the phone have no status line, so Claude Code is asked too
    Process { id: asker; command: ["python3", "-I", Quickshell.shellPath("claude-line.py"), "ask"]; onExited: numbers.reload() }
    Timer { running: root.connected && root.wantsLimits; repeat: true; triggeredOnStart: true; interval: 300000; onTriggered: asker.running = true }
    // The file is not there before the first answer, and a new file is not noticed
    Timer { running: root.connected; repeat: true; interval: 60000; onTriggered: numbers.reload() }
    property var told: ({})         // By account and limit: what was said last, so nothing is said twice
    onAccountsChanged: {
        for (const p of accounts.filter(p => p.seat !== "hidden")) for (const w of p.limits) {     // `paneled` is still the old one here
            const key = [p.id, w.label, w.length].join(), was = told[key], now = w.used >= 90 ? "low" : w.used < 50 ? "fine" : was ?? "";
            if (was !== now) told[key] = now;
            if (!Smooth.cfg.aiWarn || was === undefined && now !== "low") continue;
            if (now === "low" && was !== "low") News.say(p.name + ": " + Math.round(100 - w.used) + "% left", Read.limitName(w), "dialog-warning");
            else if (now === "fine" && was === "low") News.say(p.name + " is back", Read.limitName(w), "dialog-information");
        }
    }

    function skyIcon(sky, day) { return ({ "Clear": day ? "weather-clear" : "weather-clear-night", "Partly cloudy": day ? "weather-few-clouds" : "weather-few-clouds-night", "Cloudy": "weather-many-clouds", "Fog": "weather-fog", "Rain": "weather-showers", "Snow": "weather-snow", "Storm": "weather-storm" })[sky]; }

    // Screen time: day, app, seconds. Kept for 60 days, on this computer only, while its island is on the bar.
    readonly property alias used: kept.days
    FileView {
        id: file
        path: Smooth.state + "/smoothbar/screen.json"
        printErrors: false
        blockLoading: true
        atomicWrites: true
        JsonAdapter { id: kept; property var days: ({}) }
    }
    readonly property bool counting: Smooth.cfg.order.includes("screen")
    readonly property string front: { const t = Smooth.windows.activeTask; return counting && t.valid ? Smooth.idOf(Smooth.windows.data(t, Smooth.urlRole) ?? "") : ""; }
    property string was: ""
    property real since: Date.now()
    onFrontChanged: count()
    onCountingChanged: count()
    // shortcut: a locked screen counts until it has been still for 3 minutes; ask logind if that ever matters
    IdleMonitor { id: idle; enabled: root.counting; timeout: 180 }
    function count() {
        const now = Date.now(), secs = Math.round((now - since) / 1000), app = was;
        was = front;
        if (secs < 1 && app === front) return;
        since = now;
        // A longer gap means the computer slept
        if (!app || secs < 1 || secs > 300 || idle.isIdle) return;
        const today = key(new Date()), oldest = key(ago(60)), all = {};
        for (const d in kept.days) if (d >= oldest) all[d] = kept.days[d];
        all[today] = Object.assign({}, all[today], { [app]: (all[today]?.[app] ?? 0) + secs });
        kept.days = all;
    }
    property bool fresh: false      // Something to save
    Timer { running: root.counting; repeat: true; interval: 30000; onTriggered: { root.count(); if (root.fresh) { root.fresh = false; file.writeAdapter(); } } }
    onUsedChanged: if (used[key(new Date())]) fresh = true
    function total(d) { return Object.values(kept.days[key(d)] ?? {}).reduce((a, b) => a + b, 0); }
    function top(d, n) { return Object.entries(kept.days[key(d)] ?? {}).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, n); }

    function appOf(id) { return DesktopEntries.heuristicLookup(id); }
    function appName(id) { return appOf(id)?.name ?? id.replace(/^(org|com|net|io)\..*\./, ""); }
    function appIcon(id) { return appOf(id)?.icon || "system-run"; }
}

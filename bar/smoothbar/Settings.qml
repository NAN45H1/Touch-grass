import QtQuick
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import "feeds.js" as Read

// The settings window. Every change works at once and is kept in ~/.config/smoothbar.json.
FloatingWindow {
    id: root
    property string page: "general"
    readonly property var pages: ({ general: "General", look: "Appearance", bar: "Bar", home: "Home panel", search: "Start and search", alerts: "Notifications", keys: "Shortcuts", ai: "AI limits", feeds: "Weather and accounts", privacy: "Privacy", about: "About" })
    readonly property var icons: ({ general: "configure-symbolic", look: "preferences-desktop-color-symbolic", bar: "view-list-icons-symbolic", home: "go-home-symbolic", search: "search-symbolic", alerts: "notifications-symbolic", keys: "input-keyboard-symbolic", ai: "speedometer-symbolic", feeds: "weather-clouds-symbolic", privacy: "security-high-symbolic", about: "help-about-symbolic" })
    title: "Smoothbar settings"
    implicitWidth: 880 * Smooth.cfg.size; implicitHeight: 620 * Smooth.cfg.size
    minimumSize: Qt.size(700 * Smooth.cfg.size, 420 * Smooth.cfg.size)
    color: Smooth.sheet
    function report() { const all = [], walk = i => { if (!i.visible) return; if (i instanceof Spot || i instanceof Field || i instanceof Slide) { const p = i.mapToItem(null, i.width / 2, i.height / 2); all.push([i.name || i.hint, Math.round(p.x), Math.round(p.y)]); } for (const c of i.children) walk(c); }; walk(frame); return { page: page, spots: all }; }
    property bool refused: false
    function host(url) { return url.replace(/^https:\/\/([^/]*).*$/, "$1/…"); }
    function many(n) { return n === 1 ? "1 account with limits" : n + " accounts with limits"; }
    function toggleIn(key, what) { const l = Smooth.cfg[key]; Smooth.cfg[key] = l.includes(what) ? l.filter(i => i !== what) : l.concat([what]); }

    component Head: Label { height: 40; verticalAlignment: Text.AlignBottom; bottomPadding: 8; x: 4; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
    component Note: Label { x: 4; width: (parent?.width ?? 8) - 8; topPadding: 4; bottomPadding: 8; wrapMode: Text.Wrap; elide: Text.ElideNone; font.pixelSize: 12; lineHeight: 1.2; color: Smooth.dim }
    component Line: Rectangle {     // A name, a few words, and something to change on the right
        id: line
        property string name; property string sub
        default property alias parts: side.data
        width: parent?.width ?? 0; height: sub ? Math.max(52, words.height + 37) : 52; radius: 14; color: Smooth.card
        Label { x: 16; y: line.sub ? 8 : 17; width: line.width - side.width - 44; text: line.name; font.weight: Font.DemiBold }
        Label { id: words; x: 16; y: 28; width: line.width - side.width - 44; text: line.sub; wrapMode: Text.Wrap; elide: Text.ElideNone; font.pixelSize: 12; color: Smooth.dim }
        Row { id: side; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 6 }
    }
    component Toggle: Line {
        id: toggle
        property string key; property bool on: Smooth.cfg[key] ?? false
        signal flipped()
        onFlipped: if (key) Smooth.cfg[key] = !Smooth.cfg[key]
        Switch { name: toggle.name; on: toggle.on; anchors.verticalCenter: parent.verticalCenter; onClicked: toggle.flipped() }
    }
    component Pick: Line {          // options: [words, value]
        id: pick
        property string key; property var options: []; property var now: Smooth.cfg[key]
        signal picked(var value)
        onPicked: value => { if (key) Smooth.cfg[key] = value; }
        Rectangle { width: choices.width + 6; height: 32; radius: 11; color: Smooth.well; anchors.verticalCenter: parent.verticalCenter
            Row { id: choices; x: 3; y: 3
                Repeater { model: pick.options
                    Spot { required property var modelData; readonly property bool on: pick.now === modelData[1]; name: pick.name + ": " + modelData[0]; width: word.implicitWidth + 22; height: 26; onClicked: pick.picked(modelData[1])
                        Accessible.role: Accessible.RadioButton; Accessible.checked: on
                        Rectangle { visible: parent.on; anchors.fill: parent; radius: 9; color: Smooth.veil(0.17) }
                        Label { id: word; anchors.centerIn: parent; text: parent.modelData[0]; font.pixelSize: 12; font.weight: parent.on ? Font.DemiBold : Font.Normal; color: parent.on ? Smooth.ink : Smooth.dim } } } } } }
    component Act: Line { id: act; property string word; signal pressed(); Button { name: act.word; height: 30; anchors.verticalCenter: parent.verticalCenter; onClicked: act.pressed() } }
    component Enter: Line { id: enter; property string hint; property string value; signal entered(string text)
        Field { hint: enter.hint; text: enter.value; width: 240; height: 32; anchors.verticalCenter: parent.verticalCenter; onDone: enter.entered(text.trim()) } }

    Item {
        id: frame
        width: root.width / Smooth.cfg.size; height: root.height / Smooth.cfg.size; scale: Smooth.cfg.size; transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Rectangle {
            width: 216; height: parent.height; color: Smooth.well
            Column {
                x: 12; y: 18; width: parent.width - 24; spacing: 2
                Repeater { model: Object.keys(root.pages)
                    Spot { required property string modelData; readonly property bool on: root.page === modelData; name: root.pages[modelData]; width: 192; height: 38; onClicked: { root.page = modelData; flick.contentY = 0; }
                        Rectangle { visible: parent.on; anchors.fill: parent; radius: 12; color: Qt.alpha(Smooth.accent, 0.2) }
                        Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; source: root.icons[parent.modelData]; color: parent.on ? Smooth.accent : Smooth.dim }
                        Label { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.name; font.weight: parent.on ? Font.DemiBold : Font.Normal } } }
            }
        }
        Flickable {
            id: flick
            anchors { fill: parent; leftMargin: 240; rightMargin: 24; topMargin: 14; bottomMargin: 14 }
            contentHeight: content.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Loader { id: content; width: parent.width; sourceComponent: ({ general: general, look: look, bar: bar, home: home, search: search, alerts: alerts, keys: keys, ai: ai, feeds: feeds, privacy: privacy, about: about })[root.page] }
        }
    }

    component Page: Column { width: parent?.width ?? 0; spacing: 6; bottomPadding: 10 }
    Component { id: general; Page {
        Head { text: "You" }
        Enter { name: "What to call you"; sub: "The pill greets you with it"; hint: "Your name, then Enter"; value: Smooth.cfg.name; onEntered: text => Smooth.cfg.name = text }
        Pick { name: "Size"; key: "size"; options: [["Small", 0.88], ["Normal", 1], ["Large", 1.14], ["Larger", 1.3]] }
        Toggle { name: "Step aside for games"; sub: "Not even the volume shows over a full-screen game. The bar always leaves for full-screen windows"; key: "aside" }
        Head { text: "Time" }
        Toggle { name: "Show time and date"; sub: "At the end of the bar"; key: "showTime" }
        Pick { name: "Clock"; key: "clock"; options: [["Automatic", "auto"], ["24 h", "24"], ["12 h", "12"]] }
        Toggle { name: "Week starts on Monday"; key: "mondayFirst" }
    } }
    Component { id: look; Page {
        Head { text: "Glass" }
        Pick { name: "Theme"; key: "theme"; options: [["Touch grass", "grass"], ["Dark", "dark"], ["Light", "light"], ["Like KDE", "auto"]] }
        Pick { name: "Background"; sub: "Your blurred wallpaper, or one plain colour"; key: "solid"; options: [["Wallpaper", false], ["Solid", true]] }
        Line { name: "Tint"; sub: "How strongly the glass is coloured"; Slide { width: 220; name: "Tint"; value: (Smooth.cfg.tint - 0.3) / 0.65; onMoved: to => Smooth.cfg.tint = Math.round((0.3 + to * 0.65) * 100) / 100 } }
        Line { name: "Accent"; sub: "A follows the wallpaper, K follows KDE"
            Repeater { model: ["", "system", "#7aa2f7", "#a78bfa", "#f472b6", "#fb7185", "#fb923c", "#ffe14d", "#4ade80", "#2dd4bf"]
                Spot { required property string modelData; name: "Accent: " + (modelData === "" ? "wallpaper" : modelData === "system" ? "KDE" : modelData); width: 26; height: 26; glow: false; onClicked: Smooth.cfg.accent = modelData
                    Accessible.role: Accessible.RadioButton; Accessible.checked: Smooth.cfg.accent === modelData
                    Rectangle { anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: parent.modelData === "" ? Smooth.wallAccent : parent.modelData === "system" ? kde.highlight : parent.modelData
                        Label { anchors.centerIn: parent; text: ({ "": "A", system: "K" })[parent.parent.modelData] ?? ""; font.pixelSize: 11; font.weight: Font.DemiBold; color: "#111114" } }
                    Rectangle { visible: Smooth.cfg.accent === parent.modelData; anchors.fill: parent; radius: 13; color: "transparent"; border.width: 1.8; border.color: Smooth.ink } } } }
        SystemPalette { id: kde }
        Line { name: "Typeface"; sub: Smooth.cfg.font || (Smooth.widgets ? "The one of your widgets" : "The system one")
            Button { visible: Smooth.cfg.font !== ""; flat: true; height: 30; name: "Reset"; onClicked: Smooth.cfg.font = "" }
            Button { height: 30; name: "Choose"; onClicked: fonts.open() }
            FontDialog { id: fonts; onAccepted: Smooth.cfg.font = selectedFont.family } }
        Head { text: "Motion" }
        Pick { name: "Character"; key: "calm"; options: [["Springy", false], ["Calm", true]] }
        Pick { name: "Speed"; key: "speed"; options: [["Relaxed", 0.72], ["Normal", 1], ["Snappy", 1.4]] }
        Toggle { name: "Scroll long titles"; key: "marquee" }
        Toggle { name: "Colour from the album cover"; key: "albumColour" }
    } }
    Component { id: bar; Page {
        Head { text: "Position" }
        Pick { name: "Place on the screen"; key: "edge"; options: [["Bottom", "bottom"], ["Top", "top"]] }
        Toggle { name: "On every screen"; key: "allScreens" }
        Pick { visible: Smooth.cfg.allScreens; name: "Open apps"; sub: "On the bar of each screen"; key: "appsOn"; options: [["All", "all"], ["All on main", "main"], ["Only its own", "own"]] }
        Toggle { name: "Floating panels"; sub: "Open panels without moving the icons on the bar"; key: "floating" }
        Pick { name: "Hide by itself"; sub: "Touch the edge of the screen to bring it back"; key: "hide"; options: [["Never", "never"], ["When in the way", "covered"], ["Always", "always"]] }
        Toggle { visible: Smooth.cfg.hide === "never"; name: "Keep space for the bar"; sub: "Maximised windows end above it"; key: "reserve" }
        Head { text: "Home island" }
        Line { name: "Length"; sub: "The one with the music. All the way to the left it fits what it says"; Slide { width: 160; name: parent.parent.name; value: (Smooth.cfg.homeWide - 130) / 200; onMoved: to => Smooth.cfg.homeWide = to > 0 ? Math.round(130 + to * 200) : 0 } Label { width: 48; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Smooth.cfg.homeWide ? Smooth.cfg.homeWide + " px" : "Fits"; font.pixelSize: 12 } }
        Line { name: "Height"; sub: "The other islands are 40 px"; Slide { width: 160; name: parent.parent.name; value: (Smooth.cfg.homeTall - 40) / 12; onMoved: to => Smooth.cfg.homeTall = Math.round(40 + to * 12) } Label { width: 48; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Smooth.cfg.homeTall + " px"; font.pixelSize: 12 } }
        Head { text: "Islands" }
        Note { text: "Drag islands along the bar to arrange them." }
        Pick { name: "Island in the middle"; sub: "The others go evenly on both sides"; key: "centre"; options: [["My order", ""]].concat(["pill", "apps", "status"].map(i => [Smooth.isles[i], i])) }
        Pick { name: "Or one of these"; key: "centre"; options: Object.keys(Smooth.extras).filter(i => i !== "desktop" && Smooth.cfg.order.includes(i)).map(i => [Smooth.extras[i], i]); visible: options.length > 0 }
        Repeater { model: Object.keys(Smooth.extras); Toggle { required property string modelData; name: Smooth.extras[modelData]; on: Smooth.cfg.order.includes(modelData); onFlipped: Smooth.flipExtra(modelData) } }
        Pick { visible: Smooth.cfg.order.includes("disk"); name: "On the disk island"; key: "diskBusy"; options: [["Free space", false], ["Activity", true]] }
        Head { text: "Tray icons"; visible: SystemTray.items.values.length > 0 }
        Repeater { model: SystemTray.items.values; Toggle { required property var modelData; name: Smooth.trayName(modelData); on: Smooth.onBar(modelData); onFlipped: Smooth.pinTray(modelData) } }
        Head { text: "Apps" }
        Toggle { name: "Middle-click to close an app"; sub: "Closes all its windows instead of opening a new one"; key: "middleCloses" }
        Line { name: "App icon size"; Slide { width: 160; name: "App icon size"; value: (Smooth.cfg.iconSize - 16) / 16; onMoved: to => Smooth.cfg.iconSize = Math.round(16 + to * 16) } Label { width: 40; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Smooth.cfg.iconSize + " px"; font.pixelSize: 12 } }
        Toggle { name: "Magnify icons"; key: "magnify" }
        Toggle { name: "Show names while pointing"; key: "names" }
        Repeater { model: Smooth.cfg.hidden; Act { required property string modelData; name: Feeds.appName(Smooth.idOf(modelData)); sub: "Hidden from the bar"; word: "Show again"; onPressed: root.toggleIn("hidden", modelData) } }
    } }
    Component { id: home; Page {
        Head { text: "What the pill opens" }
        Repeater { model: [["music", "Music", ""], ["timer", "Timer and focus", ""], ["stash", "Stash", "Remembers what you copied"], ["todo", "To do", ""], ["notes", "Notifications", ""], ["calendar", "Calendar", ""]]
            Toggle { required property var modelData; name: modelData[1]; sub: modelData[2]; on: !Smooth.cfg.homeOff.includes(modelData[0]); onFlipped: root.toggleIn("homeOff", modelData[0]) } }
        Head { text: "Focus" }
        Pick { name: "Length in minutes"; key: "focusMinutes"; options: [15, 25, 45, 60, 90].map(n => [String(n), n]) }
    } }
    Component { id: search; Page {
        Head { text: "Search" }
        Pick { name: "Search the web with"; key: "engine"; options: ["Google", "DuckDuckGo", "Bing", "Brave"].map(e => [e, e]) }
        Toggle { name: "Find files"; sub: "In your home folder, six folders deep"; key: "files" }
        Head { text: "Start" }
        Toggle { name: "Show recent files"; key: "recent" }
        Toggle { name: "Show all apps"; sub: "Without them only the pinned ones; search still finds everything"; key: "allApps" }
        Head { text: "Good to know" }
        Note { text: "Type a sum to calculate it, “timer 10” to start a timer, or “yt”, “gh”, “wiki” or “maps” and a few words to search there." }
    } }
    Component { id: alerts; Page {
        Head { text: "Notifications" }
        Toggle { name: "Do not disturb"; sub: "New ones wait quietly in the Home panel"; key: "quiet" }
        Toggle { name: "Show notifications in the pill"; sub: "Off, music stays there and new ones wait in the list in the Home panel"; key: "inPill" }
        Pick { name: "For how long"; key: "seconds"; options: [4, 6, 10, 20].map(n => [n + " s", n]) }
        Toggle { name: "Offer login codes"; sub: "A code from a message is one click from the clipboard"; key: "codes" }
        Toggle { name: "Screenshots"; sub: "They wait in the pill for a moment, to be dragged where you need them"; key: "shots" }
        Head { text: "Muted apps" }
        Note { visible: !Smooth.cfg.muted.length; text: "None. Point at a notification in the Home panel to mute its app." }
        Repeater { model: Smooth.cfg.muted; Act { required property string modelData; name: Feeds.appName(modelData); word: "Unmute"; onPressed: root.toggleIn("muted", modelData) } }
    } }
    Component { id: keys; Page {
        Head { text: "Shortcuts" }
        Note { text: "Win + Tab opens KDE's own window switcher. The other keys are in KDE's System Settings, under Shortcuts." }
        Repeater { model: [["Win", "Start and search"], ["Win + Space", "Start and search"], ["Alt + Tab", "Switch windows"], ["Alt + Shift + Tab", "Switch windows, backwards"], ["Win + V", "What you copied"], ["Win + N", "Notifications"], ["Win + Ctrl + V", "Sound of every app"], ["Esc", "Close"]]
            Line { required property var modelData; name: modelData[1]
                Rectangle { width: cap.implicitWidth + 20; height: 26; radius: 8; color: Smooth.veil(0.12); anchors.verticalCenter: parent.verticalCenter; Label { id: cap; anchors.centerIn: parent; text: parent.parent.parent.modelData[0]; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim } } } }
    } }
    Component { id: ai; Page {
        Head { text: "Where the numbers come from" }
        Toggle { name: "Claude Code"; sub: "Asks Claude Code itself, which keeps your sign-in to itself"; on: Feeds.connected; onFlipped: Feeds.connect(!Feeds.connected) }
        Note { visible: text !== ""; text: Feeds.trouble || (Feeds.connected ? "Connected. Limits update every five minutes." : "Switching it on adds a status line to ~/.claude/settings.json, and keeps a copy of the file. Switching it off puts back what was there.") ; color: Feeds.trouble ? Smooth.bad : Smooth.dim }
        Toggle { name: "Codex"; sub: "Reads what it writes down on this computer"; key: "codex" }
        Toggle { visible: Feeds.t3 !== null; name: "T3 Code"; sub: "Found: " + root.many(Feeds.t3); key: "t3" }
        Line { visible: Feeds.t3 === null; name: "T3 Code"; sub: "Not on this computer. It knows the limits of all accounts you use in it" }
        Repeater { model: Smooth.cfg.aiOwn; Act { required property string modelData; required property int index; name: modelData.startsWith("https://") ? root.host(modelData) : modelData.replace(/^.*\//, ""); sub: Feeds.own[index] ? root.many(Feeds.own[index]) : "No limits in there"; word: "Remove"; onPressed: root.toggleIn("aiOwn", modelData) } }
        Enter { name: "Something else"; sub: "A JSON file or an https:// address"; hint: "~/limits.json"; onEntered: text => Feeds.addOwn(text) }
        Note { visible: Feeds.ownNote !== ""; text: Feeds.ownNote; color: Smooth.bad }
        Act { name: "Example of such a file"; sub: "Any program or script can write one"; word: "Copy"; onPressed: Smooth.run(["wl-copy", "--", '{"name": "Budget", "windows": [{"label": "Tokens", "used": 40, "of": 200, "resets_at": "2027-02-01", "minutes": 43200}]}']) }
        Head { visible: Feeds.accounts.length > 0; text: "Accounts" }
        Repeater { model: Feeds.accounts.length; Pick { required property int index; readonly property var p: Feeds.accounts[index] ?? ({ name: "", maker: "", limits: [] }); readonly property var most: Read.main(p.limits, Smooth.cfg.aiWhich); name: p.name; sub: (p.name === p.maker ? "" : p.maker + ", ") + (most ? Stats.percent(Feeds.shown(most)) + (Smooth.cfg.aiUsed ? " used" : " left") : ""); now: p.seat; options: [["On the bar", "bar"], ["In the panel", "panel"], ["Hidden", "hidden"]]; onPicked: to => Feeds.seat(p.id, to) } }
        Head { text: "On the bar" }
        Toggle { name: "Show this island"; on: Smooth.cfg.order.includes("ai"); onFlipped: Smooth.flipExtra("ai") }
        Pick { name: "How much to show"; sub: "A click always shows everything"; key: "aiDetail"; options: [["Only rings", "rings"], ["Numbers", "numbers"], ["Names too", "names"]] }
        Pick { name: "Which limit"; key: "aiWhich"; options: [["The most used", "most"], ["Session", "session"], ["Week", "week"]] }
        Pick { name: "Numbers and rings show"; key: "aiUsed"; options: [["What is left", false], ["What is used", true]] }
        Head { text: "Notifications" }
        Toggle { name: "Tell me about my limits"; sub: "When one is nearly used up, and when it is back"; key: "aiWarn" }
    } }
    Component { id: feeds; Page {
        Head { text: "Weather" }
        Act { visible: !!Feeds.town; name: Feeds.town?.name ?? ""; sub: Feeds.town?.region ?? ""; word: "Remove"; onPressed: Smooth.cfg.town = null }
        Enter { visible: !Feeds.town; name: "Town"; sub: "Weather comes from Open-Meteo once you choose one"; hint: "Town, then Enter"; onEntered: text => Feeds.findTown(text) }
        Note { visible: !Feeds.town && Feeds.townNote !== ""; text: Feeds.townNote }
        Repeater { model: Feeds.town ? [] : Feeds.towns; Act { required property var modelData; name: modelData.name; sub: modelData.region; word: "Choose"; onPressed: { Smooth.cfg.town = modelData; Feeds.towns = []; } } }
        Pick { name: "Units"; key: "fahrenheit"; options: [["°C", false], ["°F", true]] }
        Head { text: "Calendars" }
        Repeater { model: Smooth.cfg.calendars; Act { required property string modelData; name: root.host(modelData); sub: Day.silent.includes(modelData) ? "Did not answer; it is asked again every half hour" : "Refreshes every half hour"; word: "Remove"; onPressed: root.toggleIn("calendars", modelData) } }
        Enter { name: "Add a calendar"; sub: root.refused ? "Only addresses that start with https:// work" : "Private .ics address from Google, Outlook or Apple"; hint: "https://…"; onEntered: text => { const u = text.replace(/^webcal:/i, "https:"); root.refused = u !== "" && !/^https:\/\/[^\s/]+/.test(u); if (u && !root.refused && !Smooth.cfg.calendars.includes(u)) Smooth.cfg.calendars = Smooth.cfg.calendars.concat([u]); } }
        Head { text: "Accounts" }
        Enter { name: "GitHub"; sub: Smooth.cfg.githubUser && !Feeds.user ? "That is not a GitHub user name" : "Shows the public contributions of this user"; hint: "User name, then Enter"; value: Smooth.cfg.githubUser; onEntered: text => { Smooth.cfg.githubUser = text; if (Feeds.user && !Smooth.cfg.order.includes("github")) Smooth.flipExtra("github"); } }
    } }
    Component { id: privacy; Page {
        Head { text: "What stays here" }
        Note { text: "There is no account and no tracking. Notes, codes, what you copied and screen time live in one folder on this computer and are never sent anywhere." }
        Toggle { name: "Remember what I copy"; sub: "Read from KDE’s own clipboard history"; key: "clipboard" }
        Act { name: "Your data"; sub: "~/.local/state/smoothbar"; word: "Open folder"; onPressed: Smooth.run(["xdg-open", Smooth.state + "/smoothbar"]) }
        Head { text: "What goes online" }
        Note { text: "Only what you switch on: weather asks Open-Meteo for the place you chose, calendars and AI limits are read from the addresses you added, and GitHub is asked for the public page of the user name you entered. Web searches open in your browser. Covers of songs come from wherever your player keeps them." }
    } }
    Component { id: about; Page {
        Head { text: "Smoothbar" }
        Note { text: "A bar for KDE Plasma in the style of Smooth by fursonek, whose design and behaviour it follows. Parts come from Slosh by mythiumv. Free software under the GPL 3.0 licence." }
        Act { name: "Smooth"; sub: "The original, for Windows"; word: "Open"; onPressed: Smooth.run(["xdg-open", "https://github.com/fursonek/smooth"]) }
        Act { name: "Welcome"; sub: "The first questions once more"; word: "Show"; onPressed: Smooth.cfg.welcomed = false }
        Act { name: "Turn off this bar"; sub: "KDE's own panel takes its place, with a button to come back"; word: "Turn off"; onPressed: Smooth.turnOff() }
    } }
}

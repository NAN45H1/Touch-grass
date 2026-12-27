import QtQuick
import Quickshell
import "words.js" as Words

// The pill opened: music, timer, things kept, the day
Item {
    id: root
    property var bar; property var pop; property var what
    property date day: new Date()
    property bool month: false
    readonly property date today: Words.day(Smooth.clock.date)
    readonly property var agenda: { Day.kept.events; return Day.agenda(day); }
    implicitWidth: 456
    implicitHeight: page.height + 36
    focus: true
    Keys.onEscapePressed: bar.home(false)
    function same(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }
    function report() {
        const all = [], walk = i => { if (!i.visible) return; if (i instanceof Spot || i instanceof Field) { const p = i.mapToItem(null, i.width / 2, i.height / 2); all.push([i instanceof Field ? i.hint : i.name, Math.round(p.x), Math.round(p.y)]); } for (const c of i.children) walk(c); };
        walk(root);
        return all;
    }
    component Tool: Spot { property string icon; property color tone: Smooth.dim; width: 30; height: 30; Glyph { anchors.centerIn: parent; size: 14; source: parent.icon; color: parent.tone } }

    component Rows: ListView {
        id: rows
        property string tab
        signal cleared()
        visible: Smooth.openTab === tab
        width: page.width; height: 186
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        footer: Item {
            width: page.width; height: rows.count && rows.tab !== "todo" ? 36 : 0
            Row {
                visible: parent.height > 0; anchors.centerIn: parent
                Button { visible: rows.tab === "stash"; height: 28; flat: true; name: "Show everything"; onClicked: root.bar.clips() }
                Button { height: 28; flat: true; name: "Clear everything"; onClicked: rows.cleared() }
            }
        }
    }

    Flickable {
        anchors { fill: parent; topMargin: 18; bottomMargin: 18; leftMargin: 18; rightMargin: 18 }
        contentHeight: page.height
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: page
            width: parent.width
            spacing: 10
            Item {
                width: parent.width; height: 52
                Label { y: 2; text: Smooth.greeting; font.pixelSize: 19; font.weight: Font.DemiBold }
                Label { y: 29; text: Qt.formatDate(root.today, "dddd, d MMMM"); font.pixelSize: 12; color: Smooth.dim }
                Label { anchors { right: menu.left; rightMargin: 6; verticalCenter: parent.verticalCenter } text: Smooth.time(Smooth.clock.date); font.pixelSize: 30; font.weight: Font.DemiBold }
                Tool { id: menu; name: "Bar menu"; icon: "configure-symbolic"; width: 34; height: 34; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onClicked: { root.bar.home(false); root.bar.barMenu(menu); } }
            }

            Rectangle {     // Music
                visible: Smooth.song && !Smooth.cfg.homeOff.includes("music")
                width: parent.width; height: 116; radius: 18
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Smooth.songColour, 0.26) }
                    GradientStop { position: 1; color: Qt.alpha(Smooth.songColour, 0.07) } }
                Spot { x: 12; y: 12; width: parent.width - 58; height: 54; glow: false; name: "Open the player"; onClicked: { root.bar.home(false); Smooth.toPlayer(); } }
                Cover { x: 12; y: 12; size: 92; radius: 13
                    Spot { anchors.fill: parent; glow: false; name: "Open the player"; onClicked: { root.bar.home(false); Smooth.toPlayer(); } } }
                Item {
                    x: 118; y: 12; width: parent.width - 130; height: 92
                    Marquee { width: parent.width - 34; text: Smooth.player?.trackTitle ?? ""; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Label { y: 20; width: parent.width - 34; text: Smooth.player?.trackArtist || "Unknown artist"; font.pixelSize: 12; color: Smooth.dim }
                    Tool { visible: Smooth.others > 1; name: "Another player"; icon: "media-playlist-shuffle-symbolic"; x: parent.width - 28; width: 28; height: 28; onClicked: Smooth.another() }
                    Seek { id: seek; y: 45; width: parent.width }
                    Label { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; text: Words.countdown(seek.position); visible: seek.visible; font.pixelSize: 11; color: Smooth.dim }
                    Label { anchors { bottom: parent.bottom; bottomMargin: 8; right: parent.right } text: Words.countdown(seek.length); visible: seek.visible; font.pixelSize: 11; color: Smooth.dim }
                    Transport { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } player: Smooth.player }
                }
            }

            Rectangle {     // Timer
                visible: !Smooth.cfg.homeOff.includes("timer") || !!Day.timer
                width: parent.width; height: 52; radius: 16; color: Smooth.card
                Item {
                    visible: !!Day.timer
                    anchors { fill: parent; leftMargin: 12; rightMargin: 9 }
                    Ring { id: ring; anchors.verticalCenter: parent.verticalCenter; value: Day.left / (Day.timer?.total ?? 1) }
                    Label { x: 40; anchors.verticalCenter: parent.verticalCenter; text: Words.countdown(Math.ceil(Day.left)); font.pixelSize: 20; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
                    Label { x: 134; anchors.verticalCenter: parent.verticalCenter; text: Day.focusing ? "Focus: alerts are quiet" : "Timer"; font.pixelSize: 12; color: Smooth.dim }
                    Tool { name: Day.timer?.paused != null ? "Resume" : "Pause"; icon: Day.timer?.paused != null ? "media-playback-start-symbolic" : "media-playback-pause-symbolic"; anchors { right: end.left; rightMargin: 4; verticalCenter: parent.verticalCenter } onClicked: Day.pause() }
                    Tool { id: end; name: "End the timer"; icon: "window-close-symbolic"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onClicked: Day.stop() }
                }
                Row {
                    id: starts
                    visible: !Day.timer
                    anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Button { name: "5 min"; onClicked: Day.start(300) }
                    Button { name: "15 min"; onClicked: Day.start(900) }
                    Button { name: "Focus " + Smooth.cfg.focusMinutes; strong: true; onClicked: Day.start(Smooth.cfg.focusMinutes * 60, true) }
                }
                Field {
                    id: length
                    property bool wrong: false
                    visible: !Day.timer
                    bare: true; icon: "chronometer-symbolic"; hint: "Timer: 1h 30m"
                    anchors { left: parent.left; leftMargin: 14; right: starts.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    onTextChanged: input.color = Smooth.ink
                    onDone: { const s = Words.duration(text); if (s) { Day.start(s); text = ""; } else input.color = Smooth.bad; }
                }
            }

            Rectangle {     // Stash, to do, notifications
                visible: Smooth.tabs.length > 0
                width: parent.width; height: 36; radius: 12; color: Smooth.well
                Row {
                    x: 3; y: 3; spacing: 3
                    Repeater {
                        model: [["stash", "Stash", 0], ["todo", "To do", Day.kept.todos.filter(t => !t.done).length], ["notes", "Notifications", News.notes.length]].filter(t => Smooth.tabs.includes(t[0]))
                        Spot {
                            required property var modelData
                            readonly property bool on: Smooth.openTab === modelData[0]
                            name: modelData[1]
                            width: (page.width - 6 - 3 * (Smooth.tabs.length - 1)) / Smooth.tabs.length; height: 30
                            onClicked: Smooth.tab = modelData[0]
                            Rectangle { visible: parent.on; anchors.fill: parent; radius: 9.5; color: Smooth.veil(0.17) }
                            Label { anchors.centerIn: parent; text: parent.name + (parent.modelData[2] ? "  " + parent.modelData[2] : ""); font.pixelSize: 12; font.weight: parent.on ? Font.DemiBold : Font.Normal; color: parent.on ? Smooth.ink : Smooth.dim }
                        }
                    }
                }
            }
            Item {
                visible: Smooth.tabs.length > 0
                width: parent.width; height: 186
                Column {
                    visible: ({ stash: stash, todo: todos, notes: notes })[Smooth.openTab]?.count === 0
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: Smooth.openTab === "todo" ? -21 : 0
                    spacing: 5
                    readonly property var words: ({ stash: ["edit-paste-symbolic", "Nothing here yet", "What you copy or drop on the pill waits here"], todo: ["checkmark-symbolic", "All done", "Write down what you must not forget"], notes: ["notifications-symbolic", "No notifications", "Enjoy the quiet"] })[Smooth.openTab] ?? ["", "", ""]
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; size: 22; source: parent.words[0]; color: Smooth.faint }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.words[1]; font.weight: Font.DemiBold; color: Smooth.dim }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.words[2]; font.pixelSize: 12; color: Smooth.dim }
                }
                Rows { id: stash; tab: "stash"; model: Day.stash; delegate: stashRow; onCleared: Day.clear() }
                Rows { id: todos; tab: "todo"; model: Day.kept.todos; delegate: todoRow; height: 144 }
                Rows { id: notes; tab: "notes"; model: News.notes; delegate: noteRow; onCleared: News.clear() }
                Field { visible: Smooth.openTab === "todo"; width: parent.width; anchors.bottom: parent.bottom; hint: "Add a to-do"; icon: "list-add-symbolic"; onDone: { Day.addTodo(text); text = ""; } }
            }

            Column {
            visible: !Smooth.cfg.homeOff.includes("calendar")
            width: parent.width; spacing: 10
            Item {      // Calendar
                width: parent.width; height: 34
                Spot {
                    name: "Whole month"; width: name1.width + 32; height: 28; x: -8; anchors.verticalCenter: parent.verticalCenter
                    onClicked: root.month = !root.month
                    Label { id: name1; x: 8; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(root.day, "MMMM yyyy"); font.pixelSize: 14; font.weight: Font.DemiBold }
                    Glyph { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } size: 12; source: root.month ? "go-up-symbolic" : "go-down-symbolic"; color: Smooth.dim }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    function step(n) { root.day = root.month ? new Date(root.day.getFullYear(), root.day.getMonth() + n, Math.min(root.day.getDate(), new Date(root.day.getFullYear(), root.day.getMonth() + n + 1, 0).getDate())) : Words.day(root.day, n * 7); }
                    Button { visible: !root.same(root.day, root.today); name: "Today"; height: 28; onClicked: root.day = root.today }
                    Tool { name: "Earlier"; icon: "go-previous-symbolic"; onClicked: parent.step(-1) }
                    Tool { name: "Later"; icon: "go-next-symbolic"; onClicked: parent.step(1) }
                }
            }
            Grid {
                id: days
                columns: 7
                readonly property date first: { const d = root.month ? new Date(root.day.getFullYear(), root.day.getMonth(), 1) : root.day; return Words.day(d, -((d.getDay() + (Smooth.cfg.mondayFirst ? 6 : 0)) % 7)); }
                readonly property int weeks: root.month ? Math.ceil((Math.round((new Date(root.day.getFullYear(), root.day.getMonth(), 1) - first) / 864e5) + new Date(root.day.getFullYear(), root.day.getMonth() + 1, 0).getDate()) / 7) : 1
                Repeater { model: 7; Label { required property int index; width: page.width / 7; height: 20; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: Smooth.dim; text: Qt.formatDate(Words.day(days.first, index), "ddd") } }
                Repeater {
                    model: days.weeks * 7
                    Item {
                        id: cell
                        required property int index
                        readonly property date date: Words.day(days.first, index)
                        readonly property bool on: root.same(date, root.day)
                        readonly property int things: { Day.kept.events; return Math.min(3, Day.agenda(date).length); }
                        width: page.width / 7; height: 40
                        Rectangle { anchors.centerIn: parent; width: 36; height: 36; radius: 12; color: cell.on ? Smooth.accent : "transparent"; border.width: !cell.on && root.same(cell.date, root.today) ? 1.5 : 0; border.color: Smooth.accent }
                        Spot { anchors.centerIn: parent; width: 36; height: 36; name: Qt.formatDate(cell.date, "d MMMM"); onClicked: root.day = cell.date }
                        Label { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; text: cell.date.getDate(); font.weight: Font.DemiBold; color: cell.on ? Smooth.accentInk : root.month && cell.date.getMonth() !== root.day.getMonth() ? Smooth.faint : Smooth.ink }
                        Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 } spacing: 2
                            Repeater { model: cell.things; Rectangle { width: 3.4; height: 3.4; radius: 1.7; color: cell.on ? Smooth.accentInk : Smooth.accent } } }
                    }
                }
            }
            Label { visible: !root.agenda.length; x: 4; height: 30; verticalAlignment: Text.AlignVCenter; text: "Nothing planned"; color: Smooth.dim }
            Column {
                visible: root.agenda.length > 0
                width: parent.width
                spacing: 4
                Repeater {
                    model: root.agenda.slice(0, 4)
                    Rectangle {
                        id: event
                        required property var modelData
                        required property int index
                        readonly property bool past: (modelData.end ?? modelData.at) < Day.now
                        width: parent.width; height: 36; radius: 11; color: Smooth.card
                        Rectangle { x: 7; y: 8; width: 3; height: 20; radius: 1.5; color: event.past ? Smooth.faint : Smooth.accent }
                        Label { x: 18; anchors.verticalCenter: parent.verticalCenter; text: event.modelData.all ? "All day" : Smooth.time(new Date(event.modelData.at)); font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
                        Label { id: called; x: 80; width: Math.min(implicitWidth, parent.width - 150); anchors.verticalCenter: parent.verticalCenter; text: event.modelData.title; color: event.past ? Smooth.dim : Smooth.ink }
                        Label { anchors { left: called.right; leftMargin: 8; right: gone.left; rightMargin: 34; verticalCenter: parent.verticalCenter } visible: width > 30; text: event.modelData.place ?? ""; font.pixelSize: 12; color: Smooth.dim }
                        Label { visible: event.index === 3 && root.agenda.length > 4; anchors { right: gone.left; rightMargin: 6; verticalCenter: parent.verticalCenter } text: "+" + (root.agenda.length - 4); font.pixelSize: 12; color: Smooth.dim }
                        Tool { id: gone; visible: event.modelData.end === undefined; name: "Delete " + event.modelData.title; icon: "window-close-symbolic"; width: 26; height: 26; anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } onClicked: Day.dropEvent(event.modelData) }
                    }
                }
            }
            Field { width: parent.width; height: 40; icon: "list-add-symbolic"; hint: root.same(root.day, root.today) ? "Add to today: lunch 13:00" : "Add to this day: lunch 13:00"
                onDone: { const what = Day.add(text, root.day); if (what === "todo") Smooth.tab = "todo"; if (what) text = ""; } }
            }
        }
    }

    Component { id: stashRow
        Spot {
            id: kept
            required property var modelData
            readonly property string first: Day.title(modelData)
            name: "Copy " + first
            width: page.width; height: 46
            onClicked: { Day.copy(modelData); News.say("Copied", first, "edit-copy"); }
            // Can be dragged into other programs
            Item { id: ghost; Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction; Drag.active: puller.active
                Drag.mimeData: Day.mime(kept.modelData) }
            DragHandler { id: puller; target: null; dragThreshold: 6 }
            StashTile { x: 6; anchors.verticalCenter: parent.verticalCenter; item: kept.modelData }
            Label { x: 50; width: parent.width - 180; anchors.verticalCenter: parent.verticalCenter; text: kept.first }
            Label { anchors { right: pinned.left; rightMargin: 4; verticalCenter: parent.verticalCenter } text: Words.ago(kept.modelData.at, Day.now); font.pixelSize: 11; color: Smooth.dim }
            Tool { id: pinned; name: kept.modelData.pinned ? "Unpin" : "Keep"; icon: "window-pin-symbolic"; tone: kept.modelData.pinned ? Smooth.accent : Smooth.dim; anchors { right: away.left; verticalCenter: parent.verticalCenter } onClicked: Day.pin(kept.modelData.id) }
            Tool { id: away; name: "Delete"; icon: "window-close-symbolic"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onClicked: Day.forget(kept.modelData.id) }
        }
    }
    Component { id: todoRow
        Spot {
            id: todo
            required property var modelData
            required property int index
            name: modelData.text
            Accessible.role: Accessible.CheckBox
            Accessible.checked: modelData.done
            width: page.width; height: 36
            onClicked: Day.tick(index)
            Rectangle { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 6; color: todo.modelData.done ? Smooth.accent : "transparent"; border.width: todo.modelData.done ? 0 : 1.6; border.color: Smooth.faint
                Glyph { visible: todo.modelData.done; anchors.centerIn: parent; size: 12; source: "checkmark-symbolic"; color: Smooth.accentInk } }
            Label { x: 38; width: parent.width - 74; anchors.verticalCenter: parent.verticalCenter; text: todo.modelData.text; color: todo.modelData.done ? Smooth.faint : Smooth.ink; font.strikeout: todo.modelData.done }
            Tool { name: "Delete"; icon: "window-close-symbolic"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onClicked: Day.dropTodo(todo.index) }
        }
    }
    Component { id: noteRow
        Spot {
            id: note
            required property var modelData
            name: modelData.app + ": " + modelData.title
            width: page.width; height: modelData.from && modelData.acts.length ? 98 : 62
            onClicked: { root.bar.home(false); News.open(modelData); }
            Row { x: 52; y: 62; spacing: 8; Repeater { model: note.modelData.from ? note.modelData.acts : []; Button { required property var modelData; height: 28; name: modelData.text; onClicked: News.press(note.modelData, modelData) } } }
            Picture { x: 8; y: 15; size: 32; source: note.modelData.icon }
            Label { x: 52; y: 7; width: parent.width - 170; text: note.modelData.title; font.weight: Font.DemiBold }
            Label { x: 52; y: 26; width: parent.width - 92; height: 32; text: note.modelData.body || note.modelData.app; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 12; color: Smooth.dim }
            Label { anchors { right: parent.right; rightMargin: 36 } y: 8; text: Words.ago(note.modelData.at, Day.now); font.pixelSize: 11; color: Smooth.dim }
            Tool { visible: note.hovered || hovered; name: News.isMuted(note.modelData) ? "Unmute this app" : "Mute this app"; tip: name; icon: News.isMuted(note.modelData) ? "notifications-symbolic" : "notifications-disabled-symbolic"; anchors { right: parent.right; rightMargin: 28; bottom: parent.bottom } onClicked: News.mute(note.modelData) }
            Tool { name: "Dismiss"; icon: "window-close-symbolic"; anchors.right: parent.right; y: (62 - height) / 2; onClicked: News.dismiss(note.modelData) }
        }
    }
}

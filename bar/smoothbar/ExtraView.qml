import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Widgets
import "feeds.js" as Read

// The panels of the smaller islands, and the weather
Item {
    id: root
    property var bar; property var pop
    property var what: null
    property string kind: pop.kind      // Stays while the panel fades
    readonly property var sizes: ({ memory: [340, 420], cpu: [340, 420], network: [340, 288], disk: [330, 110 + 72 * Math.max(1, Stats.now.disks.length)], github: [400, 260], screen: [350, 490], wallpaper: [440, 460], weather: [400, 376], ai: [404, Feeds.paneled.length ? Math.min(620, 58 + Feeds.paneled.reduce((n, p) => n + tall(p), 0)) : 210] })
    function soonest(p) { return p.limits.filter(w => w.out !== null && w.used < 99.5).sort((a, b) => a.out - b.out)[0] ?? null; }
    function tall(p) { return 66 + 44 * p.limits.length + (soonest(p) ? 20 : 0) + (p.spare > 0 ? 20 : 0); }
    implicitWidth: sizes[kind][0]
    implicitHeight: Math.min(sizes[kind][1], bar.tall - 90)
    focus: true
    Keys.onEscapePressed: pop.close()
    Component.onCompleted: { kind = kind; Stats.open = kind; }
    Component.onDestruction: if (Stats.open === kind) Stats.open = ""
    function report() { const all = [], walk = i => { if (!i.visible) return; if (i instanceof Spot) { const p = i.mapToItem(null, i.width / 2, i.height / 2); all.push([i.name, Math.round(p.x), Math.round(p.y)]); } for (const c of i.children) walk(c); }; walk(root); return all; }
    function open(url) { pop.close(); Smooth.run(["xdg-open", url]); }

    component Head: Item { property string text; property string side; width: parent?.width ?? 0; height: 30
        Label { text: parent.text; font.pixelSize: 15; font.weight: Font.DemiBold }
        Label { anchors.right: parent.right; y: 2; width: Math.min(implicitWidth, parent.width - 100); text: parent.side; font.pixelSize: 12; color: Smooth.dim } }
    component Card: Rectangle { radius: 16; color: Smooth.card }
    component App: Item { property string app; property string value; width: parent?.width ?? 0; height: 38
        Picture { size: 24; anchors.verticalCenter: parent.verticalCenter; source: Feeds.appIcon(parent.app) }
        Label { x: 36; width: parent.width - 116; anchors.verticalCenter: parent.verticalCenter; text: Feeds.appName(parent.app) }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.value; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) } }
    component Few: Label { font.pixelSize: 12; color: Smooth.dim }

    Loader {
        anchors { fill: parent; margins: 18 }
        sourceComponent: ({ memory: load, cpu: load, network: network, disk: disk, github: github, screen: screen, wallpaper: wall, weather: weather, ai: ai })[root.kind]
    }
    Component { id: load; Column {
        readonly property bool memory: root.kind === "memory"
        Head { text: parent.memory ? "Memory" : "Processor"; side: parent.memory ? Read.bytes(Stats.now.used) + " / " + Read.bytes(Stats.now.total) : "" }
        Card { width: parent.width; height: 80
            Ring { visible: root.kind === "memory"; x: 20; width: 48; height: 48; line: 6; anchors.verticalCenter: parent.verticalCenter; value: Stats.memory; ink: Stats.tone(Stats.memory) }
            Label { visible: root.kind === "memory"; x: 88; y: 14; text: Stats.percent(Stats.memory); font.pixelSize: 26; font.weight: Font.DemiBold }
            Label { visible: root.kind === "memory"; x: 88; y: 47; text: "in use"; font.pixelSize: 12; color: Smooth.dim }
            Label { visible: root.kind === "cpu"; x: 14; anchors.verticalCenter: parent.verticalCenter; text: Stats.percent(Stats.now.cpu); font.pixelSize: 26; font.weight: Font.DemiBold }
            Chart { visible: root.kind === "cpu"; x: 100; y: 12; width: parent.width - 114; height: 56; values: Stats.cpus; ink: Stats.tone(Stats.now.cpu); line: 2 } }
        Item { width: 1; height: 12 }
        Label { height: 34; verticalAlignment: Text.AlignVCenter; text: parent.memory ? "Takes the most memory" : "Works the hardest"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
        Repeater { model: Stats.top[root.kind] ?? []
            App { required property var modelData; app: modelData.app; value: root.kind === "memory" ? Read.bytes(modelData.memory) : (modelData.cpu * 100).toFixed(modelData.cpu < 0.0995 ? 1 : 0) + "%" } } } }
    Component { id: network; Column {
        readonly property var device: Networking.devices.values.find(d => d.connected)
        readonly property real peak: Stats.traffic.reduce((m, t) => Math.max(m, t[0], t[1]), 65536)
        Head { text: "Network"; side: parent.device ? parent.device.networks?.values.find(n => n.connected)?.name ?? "Cable" : "Not connected" }
        Card { width: parent.width; height: 138
            Chart { anchors { fill: parent; margins: 14 } line: 2; values: Stats.traffic.map(t => t[0] / parent.parent.peak) }
            Chart { anchors { fill: parent; margins: 14 } line: 2; filled: false; ink: Smooth.good; values: Stats.traffic.map(t => t[1] / parent.parent.peak) }
            Few { anchors { right: parent.right; rightMargin: 10 } y: 5; font.pixelSize: 10; text: Read.bytes(parent.parent.peak) + "/s" } }
        Item { width: 1; height: 12 }
        Row { spacing: 10
            Repeater { model: [["Download", "down"], ["Upload", "up"]]
                Card { required property var modelData; required property int index; width: 147; height: 64
                    Rectangle { x: 13; y: 17; width: 8; height: 8; radius: 4; color: parent.index ? Smooth.good : Smooth.accent }
                    Label { x: 28; y: 12; text: parent.modelData[0]; font.pixelSize: 12; color: Smooth.dim }
                    Label { x: 14; y: 33; text: Read.bytes(Stats.now[parent.modelData[1]]) + "/s"; font.pixelSize: 15; font.weight: Font.DemiBold } } } } } }
    Component { id: disk; Item {
        Column { width: parent.width
            Head { text: "Disks" }
            Repeater { model: Stats.now.disks.length      // By number, so the rows stay when the values change
                Item { id: drive; required property int index; readonly property var d: Stats.now.disks[index] ?? ({ name: "", path: "/", free: 0, total: 1, busy: 0 }); readonly property real full: 1 - d.free / d.total
                    width: parent.width; height: 72
                    Card { width: parent.width; height: 64
                        Spot { anchors.fill: parent; name: drive.d.name; onClicked: root.open(drive.d.path) }
                        Label { x: 14; y: 13; width: 100; text: drive.d.name; font.weight: Font.DemiBold }
                        Label { anchors { right: parent.right; rightMargin: 14 } y: 14; font.pixelSize: 12; color: Smooth.dim; text: Stats.percent(drive.d.busy) + " active · " + Read.bytes(drive.d.free) + " free" }
                        Rectangle { x: 14; y: 43; width: parent.width - 28; height: 7; radius: 3.5; color: Smooth.veil(0.12)
                            Rectangle { height: 7; radius: 3.5; width: Math.max(7, parent.width * drive.full); color: Stats.tone(drive.full) } } } } } }
        Button { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } name: "See what takes the space"; onClicked: { root.pop.close(); Smooth.run(["filelight", Smooth.home]); } } } }
    Component { id: github; Item {
        id: hub
        readonly property var first: { const d = Feeds.ago(0); d.setDate(d.getDate() - (d.getDay() + (Smooth.cfg.mondayFirst ? 6 : 0)) % 7 - 23 * 7); return d; }
        readonly property real cell: (width + 3) / 24
        readonly property bool known: Object.keys(Feeds.days).length > 0
        Head { text: "GitHub"; side: Feeds.user }
        Label { visible: !hub.known; anchors.centerIn: parent; color: Smooth.dim; text: Feeds.user ? "Nothing to show yet" : "No user name is set yet" }
        Button { visible: !Feeds.user; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } name: "Open settings"; onClicked: { root.pop.close(); Smooth.settings("feeds"); } }
        Row { visible: hub.known; y: 30; spacing: 8
            Repeater { model: [["Today", Feeds.contributed(1)], ["Week", Feeds.contributed(7)], ["Streak", Feeds.streak]]
                Card { required property var modelData; width: (hub.width - 16) / 3; height: 56
                    Label { x: 13; y: 7; text: parent.modelData[1]; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Label { x: 13; y: 32; text: parent.modelData[0]; font.pixelSize: 11; color: Smooth.dim } } } }
        Item { visible: hub.known; y: 98; width: parent.width; height: 7 * hub.cell
            Repeater { model: 168
                Rectangle { required property int index; readonly property var day: { const d = new Date(hub.first); d.setDate(d.getDate() + index); return d; }
                    x: Math.floor(index / 7) * hub.cell; y: index % 7 * hub.cell; width: hub.cell - 3; height: width; radius: 3.4
                    visible: day <= Feeds.ago(0); color: Smooth.level(Feeds.days[Feeds.key(day)]?.level ?? 0) } }
            Spot { anchors.fill: parent; glow: false; name: "Open the profile"; onClicked: root.open("https://github.com/" + Feeds.user) } } } }
    Component { id: screen; Column {
        id: time
        property int back: 0
        readonly property var day: Feeds.ago(back)
        readonly property var week: { const off = (day.getDay() + (Smooth.cfg.mondayFirst ? 6 : 0)) % 7; return [0, 1, 2, 3, 4, 5, 6].map(i => back + off - i); }     // Days ago; below 0 is still to come
        readonly property real most: Math.max(3600, ...week.map(n => n < 0 ? 0 : Feeds.total(Feeds.ago(n))))
        Item { width: parent.width; height: 40
            Label { y: 6; text: "Screen time"; font.pixelSize: 15; font.weight: Font.DemiBold }
            Spot { x: parent.width - 60; width: 28; height: 28; name: "Previous day"; onClicked: time.back++; Glyph { anchors.centerIn: parent; source: "go-previous-symbolic" } }
            Spot { x: parent.width - 30; width: 28; height: 28; name: "Next day"; visible: time.back > 0; onClicked: time.back--; Glyph { anchors.centerIn: parent; source: "go-next-symbolic" } } }
        Item { width: parent.width; height: 60
            Label { text: Read.span(Feeds.total(time.day)); font.pixelSize: 28; font.weight: Font.DemiBold }
            Label { y: 36; font.pixelSize: 12; color: Smooth.dim; text: time.back === 0 ? "Today" : time.back === 1 ? "Yesterday" : Qt.formatDate(time.day, "dddd, d MMMM") } }
        Row { height: 126; spacing: 8
            Repeater { model: time.week
                Item { id: one; required property int modelData; readonly property real sum: modelData < 0 ? 0 : Feeds.total(Feeds.ago(modelData)); readonly property bool on: modelData === time.back
                    width: (time.width - 48) / 7; height: 118
                    Rectangle { x: 4; width: parent.width - 8; height: 94; radius: 8; color: Smooth.card
                        Rectangle { visible: one.sum > 0; anchors.bottom: parent.bottom; width: parent.width; height: Math.max(8, 94 * one.sum / time.most); radius: 8; color: Qt.alpha(Smooth.accent, one.on ? 1 : 0.38) } }
                    Label { y: 99; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(Feeds.ago(one.modelData), "ddd"); font.pixelSize: 11; font.weight: one.on ? Font.DemiBold : Font.Normal; color: one.on ? Smooth.ink : Smooth.dim }
                    Spot { anchors.fill: parent; visible: one.modelData >= 0; name: Qt.formatDate(Feeds.ago(one.modelData), "dddd") + ": " + Read.span(one.sum); onClicked: time.back = one.modelData } } } }
        Few { visible: Feeds.total(time.day) === 0; height: 38; font.pixelSize: 13; text: "Nothing recorded that day" }
        Repeater { model: Feeds.top(time.day, 6); App { required property var modelData; app: modelData[0]; value: Read.span(modelData[1]) } } } }
    Component { id: wall; Item {
        Head { text: "Wallpaper" }
        ClippingRectangle { y: 34; width: parent.width; height: parent.height - 84; radius: 14; color: Smooth.card
            Image { anchors.fill: parent; asynchronous: true; source: Smooth.picture; sourceSize.width: 800; fillMode: Image.PreserveAspectCrop } }
        Button { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } name: "Change it in Wallpapers"; onClicked: { root.pop.close(); Smooth.run([Smooth.home + "/.local/bin/wallpapers"]); } } } }
    Component { id: ai; Item {
        Head { text: "AI limits"; side: "" }
        Label { x: 74; y: 2; text: Smooth.cfg.aiUsed ? "what is used" : "what is left"; font.pixelSize: 12; color: Smooth.dim }
        Spot { x: parent.width - 26; y: -4; width: 28; height: 28; name: "Settings"; onClicked: { root.pop.close(); Smooth.settings("ai"); } Glyph { anchors.centerIn: parent; size: 15; source: "configure-symbolic"; color: Smooth.dim } }
        Column { visible: !Feeds.paneled.length; anchors.centerIn: parent; spacing: 10
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Feeds.connected ? "No numbers yet. They should come within a minute." : "Choose where the numbers should come from"; color: Smooth.dim }
            Button { anchors.horizontalCenter: parent.horizontalCenter; name: "Choose sources"; onClicked: { root.pop.close(); Smooth.settings("ai"); } } }
        Flickable { y: 32; width: parent.width; height: parent.height - 32; contentHeight: cards.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: cards; width: parent.width; spacing: 10
                Repeater { model: Feeds.paneled
                    Card { id: plan; required property var modelData; width: cards.width; height: root.tall(modelData) - 10
                        readonly property var app: Feeds.appOf(modelData.maker)
                        readonly property var soon: root.soonest(modelData)
                        Picture { visible: !!plan.app; x: 15; y: 12; size: 22; source: plan.app?.icon ?? "" }
                        Rectangle { visible: !plan.app; x: 15; y: 12; width: 22; height: 22; radius: 7; color: Qt.alpha(Smooth.accent, 0.24); Label { anchors.centerIn: parent; text: plan.modelData.maker.charAt(0).toUpperCase(); font.pixelSize: 12; font.weight: Font.DemiBold } }
                        Label { id: called; x: 46; y: 13; width: Math.min(implicitWidth, 180); text: plan.modelData.name; font.pixelSize: 14; font.weight: Font.DemiBold }
                        Few { anchors { left: called.right; leftMargin: 7 } y: 15; visible: plan.modelData.name !== plan.modelData.maker; text: plan.modelData.maker }
                        Few { anchors { right: parent.right; rightMargin: 15 } y: 15; font.pixelSize: 11; readonly property real old: Smooth.clock.date.getTime() / 1000 - plan.modelData.seen; visible: old > 1800; text: "Last seen " + Read.span(old) + " ago" }
                        Column { x: 15; y: 43; width: parent.width - 30
                            Repeater { model: plan.modelData.limits
                                Item { id: one; required property var modelData; width: parent.width; height: 44
                                    readonly property real wait: modelData.resets - Smooth.clock.date.getTime() / 1000
                                    Label { width: parent.width - 180; text: Read.limitName(one.modelData); color: Smooth.dim }
                                    Few { anchors { right: parent.right; rightMargin: 48 } y: 1; text: !one.modelData.resets ? "" : one.wait > 0 ? "resets in " + Read.span(one.wait) : "just reset" }
                                    Label { anchors.right: parent.right; text: Stats.percent(Feeds.shown(one.modelData)); font.weight: Font.DemiBold; color: one.modelData.used > 80 ? Stats.tone(one.modelData.used / 100) : Smooth.ink }
                                    Rectangle { id: rail; y: 25; width: parent.width; height: 7; radius: 3.5; color: Smooth.veil(0.12)
                                        Rectangle { visible: Feeds.shown(one.modelData) > 0; height: 7; radius: 3.5; width: Math.max(7, parent.width * Math.min(1, Feeds.shown(one.modelData))); color: Stats.tone(one.modelData.used / 100) }
                                        // Where an even pace would be by now
                                        Rectangle { visible: one.modelData.gone !== null; y: -2; width: 2; height: 11; radius: 1; color: Qt.alpha(Smooth.ink, 0.55); x: Math.max(1, Math.min(rail.width - 3, rail.width * (Smooth.cfg.aiUsed ? one.modelData.gone : 1 - one.modelData.gone))) } } } }
                            Label { visible: !!plan.soon; height: 20; font.pixelSize: 12; color: Smooth.warn; text: plan.soon ? Read.limitName(plan.soon) + ": at this pace runs out in " + Read.span(plan.soon.out) : "" }
                            Label { visible: plan.modelData.spare > 0; height: 20; font.pixelSize: 12; color: Smooth.dim; text: plan.modelData.spare + (plan.modelData.spare === 1 ? " reset" : " resets") + " left to use" } } } } } } } }
    Component { id: weather; Item {
        id: sky
        readonly property var w: Feeds.weather
        readonly property real low: w ? Math.min(...w.days.map(d => d.low)) : 0
        readonly property real high: w ? Math.max(...w.days.map(d => d.high)) : 1
        function deg(t) { return Feeds.degrees(t); }
        Label { visible: !sky.w; anchors.centerIn: parent; color: Smooth.dim; text: Feeds.town ? "No forecast yet" : "No town is set yet" }
        Column { visible: !!sky.w; width: parent.width
            Item { width: parent.width; height: 72
                Picture { size: 48; y: 6; source: sky.w ? Feeds.skyIcon(sky.w.sky, sky.w.day) : "" }
                Label { x: 66; y: 6; text: sky.deg(sky.w?.temp ?? 0); font.pixelSize: 38; font.weight: Font.DemiBold }
                Label { anchors.right: parent.right; y: 11; text: Feeds.town?.name ?? ""; font.pixelSize: 15; font.weight: Font.DemiBold }
                Label { anchors.right: parent.right; y: 33; text: sky.w?.sky ?? ""; font.pixelSize: 12; color: Smooth.dim } }
            Row { height: 34
                Repeater { model: sky.w ? [["Feels like", sky.deg(sky.w.feels)], ["Wind", Math.round(sky.w.wind) + " km/h"], ["Humidity", Math.round(sky.w.humidity) + "%"]] : []
                    Row { required property var modelData; width: sky.width / 3; spacing: 5; Few { text: parent.modelData[0] } Label { text: parent.modelData[1]; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim } } } }
            Card { width: parent.width; height: 92
                Row { x: 8; y: 8
                    Repeater { model: sky.w?.hours ?? []
                        Item { id: hour; required property var modelData; width: (sky.width - 16) / 7; height: 76
                            Few { font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter; text: Smooth.twelve ? (hour.modelData.hour % 12 || 12) + (hour.modelData.hour < 12 ? " AM" : " PM") : hour.modelData.hour + ":00" }
                            Picture { y: 18; size: 22; anchors.horizontalCenter: parent.horizontalCenter; source: Feeds.skyIcon(hour.modelData.sky, hour.modelData.hour >= 6 && hour.modelData.hour < 21) }
                            Label { y: 43; anchors.horizontalCenter: parent.horizontalCenter; text: sky.deg(hour.modelData.temp); font.weight: Font.DemiBold }
                            Label { y: 61; anchors.horizontalCenter: parent.horizontalCenter; visible: hour.modelData.rain >= 10; text: Math.round(hour.modelData.rain) + "%"; font.pixelSize: 10; color: Smooth.accent } } } } }
            Item { width: 1; height: 8 }
            Repeater { model: sky.w?.days ?? []
                Item { id: day; required property var modelData; required property int index; width: sky.width; height: 27
                    Label { anchors.verticalCenter: parent.verticalCenter; text: day.index === 0 ? "Today" : Qt.formatDate(new Date(day.modelData.date + "T12:00"), "dddd") }
                    Picture { x: 114; size: 20; anchors.verticalCenter: parent.verticalCenter; source: Feeds.skyIcon(day.modelData.sky, true) }
                    Label { x: 142; width: 38; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: sky.deg(day.modelData.low); font.pixelSize: 12; color: Smooth.dim }
                    Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: sky.deg(day.modelData.high); font.pixelSize: 12; font.weight: Font.DemiBold }
                    Rectangle { id: rail; x: 190; width: parent.width - 230; height: 5; radius: 2.5; anchors.verticalCenter: parent.verticalCenter; color: Smooth.veil(0.12)
                        readonly property real range: Math.max(1, sky.high - sky.low)
                        Rectangle { x: rail.width * (day.modelData.low - sky.low) / rail.range; width: Math.max(5, rail.width * (day.modelData.high - day.modelData.low) / rail.range); height: 5; radius: 2.5
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Smooth.accent } GradientStop { position: 1; color: Smooth.warn } } } } } } } } }
}

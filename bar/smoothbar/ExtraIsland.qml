import QtQuick
import Quickshell.Widgets
import "feeds.js" as Read

// One of the smaller islands: a value at a glance, and its panel on a click
Island {
    id: root
    required property var bar
    required property string kind
    readonly property bool wanted: Smooth.cfg.order.includes(kind)      // It may still be left out when the bar is full
    readonly property string title: Smooth.extras[kind]
    readonly property real slim: face.implicitWidth + (kind === "wallpaper" ? 10 : kind === "desktop" ? 22 : 26)
    width: slim + (bar.pads[kind] ?? 0)
    component Fixed: Label {        // Keeps the width of the longest text, so the bar does not wobble
        id: fixed
        property string sample
        width: Math.max(size.advanceWidth, implicitWidth) + 1
        font.features: ({ tnum: 1 })
        anchors.verticalCenter: parent?.verticalCenter
        TextMetrics { id: size; font: fixed.font; text: fixed.sample }
    }
    component Strong: Fixed { font.weight: Font.DemiBold }
    component Quiet: Fixed { font.pixelSize: 12; color: Smooth.dim }
    component Gauge: Ring { property string icon; width: 24; height: 24; line: 2.4; ink: Stats.tone(value); anchors.verticalCenter: parent?.verticalCenter; Glyph { anchors.centerIn: parent; size: 11; source: parent.icon; color: Smooth.dim } }
    Spot {
        anchors { fill: parent; margins: 4 }
        name: root.title
        deep: true
        tip: root.kind === "ai" && Smooth.cfg.aiDetail === "rings" && Feeds.barWords || root.title
        loose: 9
        onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.barMenu(root) : root.kind === "desktop" ? Smooth.showDesktop() : root.bar.show(root.kind, root.bar.at(root))
        onDragged: x => { root.bar.quiet(); root.bar.carry(root.kind, x); }
        onDropped: root.bar.drop(root.kind)
    }
    Loader {
        id: face
        anchors.centerIn: parent
        height: parent.height
        active: root.wanted
        sourceComponent: ({ memory: memory, cpu: cpu, disk: disk, network: network, github: github, screen: screen, wallpaper: wall, ai: ai, desktop: desktop })[root.kind]
    }
    Component { id: desktop; Glyph { size: 18; source: "user-desktop-symbolic" } }
    Component { id: memory; Row { spacing: 7
        Gauge { value: Stats.memory; icon: Qt.resolvedUrl("memory.svg") }
        Strong { sample: "88%"; text: Stats.percent(Stats.memory) }
        Quiet { sample: "88.8 GB"; text: Read.bytes(Stats.now.used) } } }
    Component { id: cpu; Row { spacing: 7
        Glyph { size: 15; source: Qt.resolvedUrl("cpu.svg"); color: Smooth.dim; anchors.verticalCenter: parent.verticalCenter }
        Strong { sample: "88%"; text: Stats.percent(Stats.now.cpu) }
        Chart { width: 52; height: 18; anchors.verticalCenter: parent.verticalCenter; values: Stats.cpus.slice(-30); ink: Stats.tone(Stats.now.cpu) } } }
    Component { id: disk; Row { spacing: 6
        readonly property var first: Stats.now.disks[0]
        Gauge { value: !parent.first ? 0 : Smooth.cfg.diskBusy ? parent.first.busy : 1 - parent.first.free / parent.first.total; icon: "drive-harddisk-symbolic" }
        Strong { sample: "888 GB"; text: !parent.first ? "" : Smooth.cfg.diskBusy ? Stats.percent(parent.first.busy) : Read.bytes(parent.first.free) }
        Quiet { text: Smooth.cfg.diskBusy ? "active" : "free" } } }
    Component { id: network; Row { spacing: 4
        Strong { text: "↓"; color: Smooth.leaf } Quiet { sample: "88.8 MB/s"; color: Smooth.ink; text: Read.bytes(Stats.now.down) + "/s" }
        Item { width: 4; height: 1 }
        Strong { text: "↑"; color: Smooth.leaf } Quiet { sample: "88.8 MB/s"; color: Smooth.ink; text: Read.bytes(Stats.now.up) + "/s" } } }
    Component { id: github; Row { spacing: 6
        Glyph { size: 14; source: "code-context-symbolic"; color: Smooth.dim; anchors.verticalCenter: parent.verticalCenter }
        Strong { text: Feeds.contributed(1) }
        Quiet { text: "today" }
        Row { spacing: 3; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: 7; Rectangle { required property int index; width: 10; height: 10; radius: 3; color: Smooth.level(Feeds.days[Feeds.key(Feeds.ago(6 - index))]?.level ?? 0) } } } } }
    Component { id: screen; Row { spacing: 4
        Repeater { model: Feeds.top(Smooth.clock.date, 3); Picture { required property var modelData; size: 20; anchors.verticalCenter: parent?.verticalCenter; source: Feeds.appIcon(modelData[0]) } }
        Strong { leftPadding: 4; text: Read.span(Feeds.total(Smooth.clock.date)) }
        // By day after two hours, for half an hour of screen time; by night from 23:00 to 23:30: so once
        Strong { readonly property real sum: Feeds.total(Smooth.clock.date); visible: text !== ""; color: Smooth.accent
            text: !Smooth.grass ? "" : Smooth.night ? (Smooth.clock.hours === 23 && Smooth.clock.minutes < 30 ? "· the grass is asleep" : "") : sum >= 7200 && sum < 9000 ? "· touch grass?" : "" } } }
    Component { id: ai; Row { spacing: 7
        Glyph { visible: !Feeds.onBar.length; size: 14; source: "speedometer-symbolic"; color: Smooth.dim; anchors.verticalCenter: parent.verticalCenter }
        Quiet { visible: !Feeds.onBar.length; text: "AI limits" }
        Item { visible: Feeds.onBar.length > 0 && Smooth.cfg.aiDetail === "rings"; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: Feeds.onBar.slice(0, 3); Ring { required property var modelData; required property int index; anchors.centerIn: parent; width: 24 - 8 * index; height: width; line: 2.4; value: Feeds.shown(modelData); ink: modelData.used > 80 ? Stats.tone(modelData.used / 100) : Smooth.dim } } }
        Repeater { model: Smooth.cfg.aiDetail !== "rings" ? Feeds.onBar : []
            Row { id: one; required property var modelData; spacing: 6; anchors.verticalCenter: parent?.verticalCenter; Ring { width: 18; height: 18; line: 3; value: Feeds.shown(one.modelData); ink: Stats.tone(one.modelData.used / 100); anchors.verticalCenter: parent.verticalCenter } Quiet { visible: Smooth.cfg.aiDetail === "names"; text: one.modelData.name } Strong { sample: "88%"; text: Stats.percent(Feeds.shown(one.modelData)) } } } } }
    Component { id: wall; Item { implicitWidth: 74
        ClippingRectangle { anchors { fill: parent; topMargin: 5; bottomMargin: 5 } radius: height / 2; color: Smooth.card
            Image { anchors.fill: parent; asynchronous: true; source: Smooth.picture; sourceSize.width: 148; fillMode: Image.PreserveAspectCrop } } } }
}

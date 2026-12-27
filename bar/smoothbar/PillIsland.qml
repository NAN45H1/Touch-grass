import QtQuick
import "words.js" as Words

// The pill says the one thing that matters now, and opens into the player or Home
Island {
    id: pill
    required property var bar
    property bool home: false
    readonly property string face: News.flash ? "flash" : News.toast ? "toast" : Shots.shot && !bar.offering && shotFresh.running ? "shot" : News.code ? "code" : Day.timer ? "timer" : Smooth.playing ? "song" : Day.next ? "next" : Smooth.song ? "song" : "idle"
    property bool grown: false      // From when Home opens until the pill has its own size again
    readonly property real rest: grown ? Math.max(usual, shown?.implicitWidth ?? 0) : wide.value
    onWidthChanged: if (grown && !home && Math.abs(width - wide.to) < 0.5) grown = false
    onHomeChanged: if (home) grown = true
    readonly property alias hovered: over.hovered
    readonly property real toastTall: News.toast?.acts?.length ? 102 : 62
    readonly property var shown: faces.item
    readonly property real high: Smooth.cfg.homeTall
    readonly property real usual: Smooth.cfg.homeWide       // 0: as wide as what it says, as in Smooth. Else: The same whatever song it is; only notifications, events, Home and long names need more
    width: wide.value
    height: tall.value
    radius: Math.min(height / 2, home ? 28 : 26)
    // The last screenshot waits in the pill for half a minute
    Timer { id: shotFresh; interval: 36000; onTriggered: Shots.shot = null }
    Connections { target: Shots; function onTaken() { shotFresh.restart(); } }
    function report() { return homeLoader.item?.report() ?? []; }
    onFaceChanged: swap.restart()
    Springy { id: wide; to: pill.home ? 456 : Math.max(pill.usual, pill.shown?.implicitWidth ?? 0); period: pill.home ? 67 : 53; damping: pill.home ? 0.78 : 1 }
    Springy { id: tall; to: pill.home ? Math.min(homeLoader.item?.implicitHeight ?? 400, pill.bar.tall - 24) : pill.face === "toast" ? toastTall : high; period: pill.home ? 67 : 53; damping: pill.home ? 0.78 : 1 }
    HoverHandler { id: over; margin: 8; onHoveredChanged: News.resting = hovered }

    MouseArea {
        anchors { fill: parent; topMargin: pill.bar.atTop ? -11 : 0; bottomMargin: pill.bar.atTop ? 0 : -11 }
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        Accessible.role: Accessible.Button
        Accessible.name: "Home"
        onClicked: mouse => {
            if (pill.home) return;      // Beside its buttons it is still Home
            if (mouse.button === Qt.RightButton) pill.bar.barMenu(pill);
            else if (pill.face === "toast" && News.toast.id) News.open(News.toast);
            else if (pill.face === "shot") pill.bar.offer();
            else if (pill.face === "code") News.copyCode();
            else pill.bar.home(true);
        }
    }
    WheelHandler { enabled: !pill.home; onWheel: event => Smooth.louder(event.angleDelta.y / 2400) }
    // Files and text dropped here are kept in the stash
    DropArea {
        id: drop
        anchors.fill: parent
        onDropped: event => {
            if (event.hasUrls) Day.keep({ kind: "files", text: "", files: event.urls.map(String) });
            else if (event.hasText) Day.keep({ kind: "text", text: event.text, files: [] });
            else return;
            event.accept(Qt.CopyAction);
            Smooth.tab = "stash";
        }
    }
    Timer { running: drop.containsDrag && !pill.bar.homely; interval: 500; onTriggered: { Smooth.tab = "stash"; pill.bar.home(true); } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.color: Smooth.accent; border.width: 2; visible: drop.containsDrag }

    // Cuts what is inside while the pill grows; clipping the pill itself would cut its shadow
    Item { id: inside; anchors.fill: parent; clip: true }
    Loader {
        id: faces
        parent: inside
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: pill.bar.atTop ? undefined : parent.bottom
        anchors.top: pill.bar.atTop ? parent.top : undefined
        width: item?.implicitWidth ?? 0; height: pill.face === "toast" ? pill.toastTall : pill.high
        opacity: pill.home ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: pill.home ? 80 : 150 } }
        sourceComponent: ({ flash: flashFace, toast: toastFace, shot: shotFace, code: codeFace, timer: timerFace, song: songFace, next: nextFace, idle: idleFace })[pill.face]
        NumberAnimation { id: swap; target: faces.item; property: "opacity"; from: 0; to: 1; duration: 150 }
    }
    component Face: Item { implicitHeight: pill.high; property real pad: 18; property real shift: 0; default property alias parts: line.data; implicitWidth: line.width + pad * 2
        Row { id: line; anchors.centerIn: parent; anchors.horizontalCenterOffset: parent.shift; height: parent.height; spacing: 10 } }
    component Mid: Label { anchors.verticalCenter: parent?.verticalCenter }
    component Sign: Glyph { anchors.verticalCenter: parent?.verticalCenter }
    Component { id: idleFace
        Face { pad: pill.usual ? 14 : 18
            Rectangle { width: 7; height: 7; radius: 3.5; color: Smooth.leaf; anchors.verticalCenter: parent.verticalCenter }
            Mid { text: Smooth.greeting; width: pill.usual ? Math.min(implicitWidth, pill.usual - 45) : implicitWidth; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; font.weight: Font.DemiBold }
        }
    }
    Component { id: shotFace
        Face { pad: 12
            Picture { anchors.verticalCenter: parent.verticalCenter; size: 30; source: Shots.shot?.files[0] ?? "" }
            Column { anchors.verticalCenter: parent.verticalCenter; Label { text: "Screenshot"; font.weight: Font.DemiBold } Label { text: "Click to see it again"; font.pixelSize: 11; color: Smooth.dim } }
        }
    }
    Component { id: flashFace
        Face {
            Sign { source: News.flash?.icon ?? "" }
            Rectangle { visible: News.flash?.value !== undefined; width: 65; height: 6; radius: 3; color: Smooth.veil(0.12); anchors.verticalCenter: parent.verticalCenter
                Rectangle { height: 6; radius: 3; color: Smooth.accent; width: News.flash?.value > 0 ? Math.max(6, 65 * Math.min(1, News.flash.value)) : 0; Behavior on width { NumberAnimation { duration: 80 } } } }
            Mid { text: News.flash?.text ?? Math.round((News.flash?.value ?? 0) * 100) + "%"; width: News.flash?.text ? implicitWidth : 36; font.weight: Font.DemiBold }
        }
    }
    Component { id: toastFace
        Item {
            id: toast
            property var note: News.toast
            Connections { target: News; function onToastChanged() { if (News.toast) toast.note = News.toast; } }
            readonly property real text: Math.max(150, Math.min(330, Math.max(head.implicitWidth, body.implicitWidth)), answers.width - 38)
            implicitWidth: 16 + 32 + 13 + text + 8 + 30 + 12
            Picture { x: 16; y: 14; size: 34; source: toast.note?.icon ?? "" }
            Label { id: head; x: 61; y: 12; width: toast.text; text: toast.note?.title ?? ""; font.weight: Font.DemiBold }
            Label { id: body; x: 61; y: 31; width: toast.text; text: (toast.note?.body || toast.note?.app || "").replace(/\n/g, " · "); font.pixelSize: 12; color: Smooth.dim }
            Row { id: answers; x: 61; y: 58; spacing: 8; visible: !!toast.note?.acts?.length
                Repeater { model: toast.note?.acts ?? []; Button { required property var modelData; height: 30; name: modelData.text; onClicked: News.press(toast.note, modelData) } } }
            Spot { name: "Dismiss"; x: parent.width - 42; y: 17; width: 28; height: 28; onClicked: News.dismiss(toast.note)
                Glyph { anchors.centerIn: parent; size: 14; source: "window-close-symbolic"; color: Smooth.dim } }
        }
    }
    Component { id: codeFace
        Face {
            readonly property string digits: News.code?.digits ?? ""
            Sign { source: "password-show-on-symbolic"; size: 14; color: Smooth.dim }
            Mid { text: parent.parent.digits.length === 6 ? parent.parent.digits.slice(0, 3) + " " + parent.parent.digits.slice(3) : parent.parent.digits; font.pixelSize: 16; font.weight: Font.DemiBold }
            Sign { size: 14; source: News.code?.copied ? "checkmark-symbolic" : "edit-copy-symbolic"; color: News.code?.copied ? Smooth.good : Smooth.dim }
        }
    }
    Component { id: timerFace
        Face { pad: 10
            Ring { anchors.verticalCenter: parent.verticalCenter; value: Day.left / (Day.timer?.total ?? 1)
                Glyph { anchors.centerIn: parent; size: 12; source: "chronometer-symbolic"; color: Smooth.dim } }
            Mid { text: Words.countdown(Math.ceil(Day.left)); font.pixelSize: 15; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
            Mid { text: Day.timer?.paused != null ? "Paused" : Day.focusing ? "Focus" : "Timer"; font.pixelSize: 12; color: Smooth.dim }
            Spot { name: Day.timer?.paused != null ? "Resume" : "Pause"; width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter; onClicked: Day.pause()
                Glyph { anchors.centerIn: parent; size: 15; source: Day.timer?.paused != null ? "media-playback-start-symbolic" : "media-playback-pause-symbolic"; color: Smooth.dim } }
        }
    }
    Component { id: nextFace
        Face {
            readonly property int wait: Math.ceil(((Day.next?.at ?? 0) - Day.now) / 60000)
            Sign { source: "view-calendar-symbolic"; size: 15; color: Smooth.accent }
            Mid { text: Day.next?.title ?? ""; width: Math.min(implicitWidth, 210); font.weight: Font.DemiBold }
            Mid { text: parent.parent.wait > 0 ? "in " + parent.parent.wait + " min" : "now"; font.pixelSize: 12; color: Smooth.dim }
        }
    }
    Component { id: songFace
        Face { pad: 12; shift: pill.usual ? 0 : -4
            Cover { id: art; size: pill.high - 16; radius: 9; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: pill.usual ? pill.usual - 24 - art.size - 26 - 20 : words + 4      // What the cover, the wave and the gaps leave
                readonly property real words: pill.usual ? width : Math.max(60, Math.min(210, Math.max(title.implicitWidth, artist.implicitWidth) + 2))
                Marquee { id: title; width: parent.words; text: Smooth.player?.trackTitle ?? ""; font.weight: Font.DemiBold }
                Label { id: artist; width: parent.words; text: Smooth.player?.trackArtist ?? ""; visible: text !== ""; font.pixelSize: 12; color: Smooth.dim }
            }
            Wave { anchors.verticalCenter: parent.verticalCenter }
        }
    }

    Loader {
        id: homeLoader
        parent: inside
        active: pill.home || opacity > 0
        opacity: pill.home ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: pill.home ? 150 : 80 } }
        width: 456
        anchors.horizontalCenter: parent.horizontalCenter
        height: pill.height
        source: "HomeView.qml"
        onLoaded: { item.bar = pill.bar; item.forceActiveFocus(); }
    }
}

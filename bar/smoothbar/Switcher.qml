import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.keyboardindicator as Keys2
import org.kde.taskmanager as TM
import "find.js" as Find

// Alt+Tab: live pictures of every window, numbered, filtered by typing. Letting go of Alt goes there.
Island {
    id: root
    required property var bar
    property bool open: false           // Choosing; the pictures come 90 ms later, so a quick press only switches
    property bool shown: false
    property string filter: ""
    property int at: 0
    property var all: []                // Fixed while choosing: { row, title }
    readonly property var list: all.filter(w => !filter || Find.score(filter, w.title) || Find.score(filter, w.app))
    readonly property var shape: Find.grid(list.length, bar.wide, bar.tall)
    readonly property int rows: Math.ceil(list.length / shape.columns)
    readonly property real tall: shape.tile / 1.6 + 32
    onListChanged: at = Math.max(0, Math.min(at, list.length - 1))

    function step(back) {
        if (!open) {
            const M = Smooth.windows, found = [];
            for (let i = 0; i < M.count; i++) {
                const get = role => M.data(M.index(i, 0), role);
                if (get(TM.AbstractTasksModel.IsWindow)) found.push({ row: M.makePersistentModelIndex(i), title: get(Qt.DisplayRole) ?? "", app: get(TM.AbstractTasksModel.AppName) ?? "", active: get(TM.AbstractTasksModel.IsActive) === true });
            }
            if (!found.length) return;
            filter = ""; all = found;
            at = found[0].active ? 0 : -1;      // With nothing in front, the first one is meant
            if (at < 0 && back) at = 0;
            open = true;
            late.restart();
            watch.restart();
            forceActiveFocus();
        }
        at = (at + (back ? -1 : 1) + list.length) % list.length;
    }
    function done() { const to = list[at]; end(); if (to) Smooth.windows.requestActivate(to.row); }
    function end() { open = shown = false; late.stop(); watch.stop(); }
    Timer { id: late; interval: 90; onTriggered: root.shown = true }
    // Alt may be let go before this window has the keyboard, so the key itself is asked
    Keys2.KeyState { id: alt; key: Qt.Key_Alt; onPressedChanged: if (!pressed && root.open) root.done() }
    Timer { id: watch; interval: 60; onTriggered: if (root.open && !alt.pressed) root.done() }

    Keys.onPressed: event => {
        const k = event.key, n = list.length;
        event.accepted = true;
        if (k === Qt.Key_Escape) end();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) done();
        else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) step(k === Qt.Key_Backtab || event.modifiers & Qt.ShiftModifier);
        else if (k === Qt.Key_Backspace) filter = filter.slice(0, -1);
        else if (k >= Qt.Key_1 && k <= Qt.Key_9) { if (k - Qt.Key_1 < n) { at = k - Qt.Key_1; done(); } }
        else if (!n) { if (k >= Qt.Key_A && k <= Qt.Key_Z) return; }
        else if (k === Qt.Key_Left || k === Qt.Key_Right) at = (at + (k === Qt.Key_Left ? n - 1 : 1)) % n;
        else if (k === Qt.Key_Up || k === Qt.Key_Down) { const to = at + (k === Qt.Key_Up ? -1 : 1) * shape.columns; if (to >= 0 && to < n) at = to; else if (k === Qt.Key_Down && Math.floor(at / shape.columns) < rows - 1) at = n - 1; }
        else if (k === Qt.Key_Delete) close(at);
        else if (k >= Qt.Key_A && k <= Qt.Key_Z || k === Qt.Key_Space && filter) filter += k === Qt.Key_Space ? " " : String.fromCharCode(k).toLowerCase();
        else event.accepted = false;
    }
    Keys.onReleased: event => { if (event.key === Qt.Key_Alt && open) done(); }
    function close(i) { const w = list[i]; Smooth.windows.requestClose(w.row); all = all.filter(x => x !== w); if (!all.length) end(); }
    function report() { return { list: list.map(w => w.title), at: at, shown: shown, filter: filter, live: [...Array(tiles.count).keys()].map(i => tiles.itemAt(i)?.live ?? false) }; }

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.shown ? 120 : 80 } }
    radius: 28
    width: list.length ? Math.max(260, shape.columns * shape.tile + 32) : 380
    height: (list.length ? rows * tall + 32 : 130) + (filter ? 40 : 0)
    x: Math.round((bar.wide - width) / 2); y: Math.round((bar.tall - height) / 2)
    scale: grow.value
    Springy { id: grow; to: root.shown ? 1 : 0.96; period: 67; damping: 0.78 }

    Glyph { visible: root.filter !== ""; x: 24; y: 24; size: 14; source: "search-symbolic"; color: Smooth.dim }
    Label { visible: root.filter !== ""; x: 48; y: 20; text: root.filter; font.pixelSize: 14 }
    Label { visible: !root.list.length; anchors.centerIn: parent; anchors.verticalCenterOffset: 14; text: "Nothing matches"; font.weight: Font.DemiBold; color: Smooth.dim }
    // Pointing chooses only once the pointer has really moved
    HoverHandler { id: over; property point from; property bool moved: false; enabled: root.shown
        onPointChanged: if (hovered && !moved) { const p = point.scenePosition; if (from.x < 0) from = p; else moved = Math.hypot(p.x - from.x, p.y - from.y) > 4; } }
    onShownChanged: { over.moved = false; over.from = Qt.point(-1, -1); }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16 + (root.filter ? 40 : 0)
        width: root.shape.columns * root.shape.tile
        Repeater {
            id: tiles
            model: root.visible ? root.list : []
            Item {
                id: tile
                required property var modelData
                required property int index
                readonly property bool on: index === root.at
                readonly property alias live: picture.live
                readonly property var info: { const M = Smooth.windows, r = modelData.row, T = TM.AbstractTasksModel; return { Geometry: M.data(r, T.Geometry), IsMinimized: M.data(r, T.IsMinimized), WinIdList: M.data(r, T.WinIdList), icon: Smooth.cfg.icons[String(M.data(r, T.LauncherUrlWithoutIcon))] ?? M.data(r, Qt.DecorationRole) }; }
                readonly property int line: Math.floor(index / root.shape.columns)
                // A last row that is not full stands in the middle
                x: (index % root.shape.columns + Math.max(0, (line + 1) * root.shape.columns - root.list.length) / 2) * width; y: line * height
                width: root.shape.tile; height: root.tall
                Rectangle { anchors { fill: parent; margins: 4 } radius: 16; color: tile.on ? Qt.alpha(Smooth.accent, 0.18) : "transparent"; border.color: Smooth.accent; border.width: tile.on ? 1.5 : 0 }
                Spot { id: spot; anchors { fill: parent; margins: 4 } glow: false; name: tile.modelData.title
                    onHoveredChanged: if (hovered && over.moved) root.at = tile.index
                    onClicked: mouse => { if (mouse.button === Qt.MiddleButton) root.close(tile.index); else { root.at = tile.index; root.done(); } } }
                Connections { target: over; function onMovedChanged() { if (over.moved && spot.hovered) root.at = tile.index; } }
                Kirigami.Icon { x: 14; y: 11; width: 17; height: 17; source: tile.info.icon }
                Label { x: 39; y: 11; width: parent.width - 74; text: tile.modelData.title; font.pixelSize: 12; font.weight: tile.on ? Font.DemiBold : Font.Normal; color: tile.on ? Smooth.ink : Smooth.dim }
                Label { visible: tile.index < 9 && !cross.visible; anchors.right: parent.right; anchors.rightMargin: 14; y: 12; text: tile.index + 1; font.pixelSize: 11; font.weight: Font.DemiBold; color: Smooth.dim }
                Spot { id: cross; visible: over.moved && (spot.hovered || hovered); name: "Close " + tile.modelData.title; x: parent.width - 32; y: 8; width: 22; height: 22; onClicked: root.close(tile.index); Glyph { anchors.centerIn: parent; size: 12; source: "window-close-symbolic"; color: Smooth.dim } }
                Rectangle {
                    x: 11; y: 34; width: parent.width - 22; height: parent.height - 45; radius: 11; clip: true; color: Smooth.card
                    Kirigami.Icon { visible: !picture.live; anchors.centerIn: parent; width: 48; height: 48; source: tile.info.icon }
                    LivePicture { id: picture; model: tile.info }
                }
            }
        }
    }
}

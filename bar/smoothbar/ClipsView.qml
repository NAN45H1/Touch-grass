import QtQuick
import "find.js" as Find
import "words.js" as Words

// What was copied, with a closer look at the chosen one
Item {
    id: root
    property var bar; property var pop
    property var what: null
    property int sort: 0
    property int at: 0
    readonly property bool grid: sort === 1
    readonly property int row: grid ? 4 : 1
    readonly property string query: Find.fold(field.text.trim())
    readonly property var list: { const all = Day.stash.filter(i => (sort === 0 || (sort === 1 ? i.kind === "image" : sort === 2 ? i.kind === "text" || i.kind === "code" : i.kind === "files")) && (!query || Find.fold(Day.title(i) + " " + i.text).includes(query))); return all.filter(i => i.pinned).concat(all.filter(i => !i.pinned)); }
    readonly property int pins: list.filter(i => i.pinned).length
    readonly property var item: list[at] ?? null
    implicitWidth: Math.min(800, bar.wide - 24)
    implicitHeight: Math.min(18 + 44 + 12 + 440 + 12 + 20 + 18, bar.tall - 80)
    onListChanged: at = Math.max(0, Math.min(at, list.length - 1))
    onQueryChanged: at = 0
    onSortChanged: newest()
    Component.onCompleted: { newest(); field.input.forceActiveFocus(); }
    onActiveFocusChanged: if (activeFocus) field.input.forceActiveFocus()
    function newest() { at = pins < list.length ? pins : 0; }      // The kept ones come first, but the last copied one is meant
    function report() { return { at: at, sort: sort, list: list.map(i => [i.kind, Day.title(i), !!i.pinned]) }; }
    function paste(i) { pop.close(); Day.paste(i); }
    function copy(i) { pop.close(); Day.copy(i); News.say("Copied", Day.title(i), "edit-copy"); }
    function menu(i, spot) {
        const link = Day.link(i), file = i.kind === "image" || i.kind === "files";
        bar.menu(spot, [{ text: "Paste", icon: "edit-paste-symbolic", run: () => Day.paste(i) }, { text: "Only copy", icon: "edit-copy-symbolic", run: () => Day.copy(i) }].concat(extra(i)).concat([{}, { text: "Delete", icon: "edit-delete-symbolic", danger: true, run: () => Day.forget(i.id) }]));
    }
    function extra(i) {
        const all = [], link = Day.link(i);
        if (i.kind === "image") all.push({ text: "Draw on it", icon: "draw-freehand-symbolic", run: () => Shots.draw(i) });
        if (i.kind === "image" || i.kind === "files") all.push({ text: "Show in folder", icon: "folder-symbolic", run: () => Shots.show(i) });
        if (link) all.push({ text: "Open link", icon: "internet-web-browser-symbolic", run: () => Smooth.run(["xdg-open", link]) });
        all.push({ text: i.pinned ? "Unpin" : "Keep", icon: "window-pin-symbolic", stays: true, run: () => Day.pin(i.id) });
        return all;
    }

    Field {
        id: field
        x: 18; y: 18; width: parent.width - 36 - tabs.width - 64; height: 44
        icon: "search-symbolic"; hint: "Search what you copied"; input.font.pixelSize: 15
        onDone: if (root.item) root.paste(root.item)
        input.Keys.onPressed: event => {
            const k = event.key, ctrl = event.modifiers & Qt.ControlModifier, n = root.list.length, i = root.item;
            event.accepted = true;
            if (k === Qt.Key_Escape) root.pop.close();
            else if (ctrl && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) root.sort = (root.sort + (k === Qt.Key_Tab ? 1 : 3)) % 4;
            else if (k === Qt.Key_Up) root.at = root.at >= root.row ? root.at - root.row : root.at;
            else if (k === Qt.Key_Down) root.at = Math.floor(root.at / root.row) < Math.floor((n - 1) / root.row) ? Math.min(n - 1, root.at + root.row) : root.at;
            else if (k === Qt.Key_PageUp) root.at = Math.max(0, root.at - 6 * root.row);
            else if (k === Qt.Key_PageDown) root.at = Math.max(0, Math.min(n - 1, root.at + 6 * root.row));
            else if (root.grid && k === Qt.Key_Left) root.at = Math.max(0, root.at - 1);
            else if (root.grid && k === Qt.Key_Right) root.at = Math.max(0, Math.min(n - 1, root.at + 1));
            else if (i && ctrl && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_C && !input.selectedText)) root.copy(i);
            else if (i && ctrl && k === Qt.Key_P) Day.pin(i.id);
            else if (i && k === Qt.Key_Delete && !input.selectedText && input.cursorPosition === input.length) Day.forget(i.id);
            else event.accepted = false;
        }
    }
    Spot { name: "Clear everything"; tip: name; anchors { right: tabs.left; rightMargin: 10 } y: 18; width: 44; height: 44; onClicked: Day.clear()
        Rectangle { z: -2; anchors.fill: parent; radius: 14; color: Smooth.well }
        Glyph { anchors.centerIn: parent; size: 16; source: "edit-delete-symbolic"; color: Smooth.dim } }
    Rectangle {
        id: tabs
        anchors { right: parent.right; rightMargin: 18 } y: 18; width: 306; height: 44; radius: 14; color: Smooth.well
        Row {
            x: 3; y: 3
            Repeater {
                model: ["All", "Pictures", "Texts", "Files"]
                Spot {
                    required property string modelData; required property int index
                    name: modelData; width: 75; height: 38
                    onClicked: { root.sort = index; field.input.forceActiveFocus(); }
                    Rectangle { visible: root.sort === parent.index; anchors.fill: parent; radius: 11; color: Smooth.veil(0.17) }
                    Label { anchors.centerIn: parent; text: parent.name; font.pixelSize: 12; font.weight: root.sort === parent.index ? Font.DemiBold : Font.Normal; color: root.sort === parent.index ? Smooth.ink : Smooth.dim }
                }
            }
        }
    }
    Column {
        visible: !root.list.length
        anchors.centerIn: parent
        spacing: 5
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.query ? "Nothing found" : "Nothing here yet"; font.weight: Font.DemiBold; color: Smooth.dim }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.query ? "" : "What you copy waits here for you"; font.pixelSize: 12; color: Smooth.dim }
    }
    component Pick: Spot {
        id: pick
        required property var modelData
        required property int index
        name: Day.title(modelData) + ", " + Words.ago(modelData.at, Day.now)
        onHoveredChanged: if (hovered) root.at = index
        onClicked: mouse => mouse.button === Qt.RightButton ? root.menu(modelData, pick) : root.paste(modelData)
        Rectangle { visible: pick.index === root.at; anchors.fill: parent; radius: 14; color: Qt.alpha(Smooth.accent, 0.18); border.color: Smooth.accent; border.width: 1.5 }
        Item { id: ghost; Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction; Drag.active: puller.active; Drag.mimeData: Day.mime(pick.modelData) }
        DragHandler { id: puller; target: null; dragThreshold: 6 }
    }
    ListView {
        visible: !root.grid
        x: 18; y: 74; width: (root.width - 36) * 0.58 - 14; height: root.height - 124
        clip: true; boundsBehavior: Flickable.StopAtBounds
        model: root.grid ? [] : root.list
        currentIndex: root.at; highlightMoveDuration: 80; highlightFollowsCurrentItem: true
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property bool on: index === root.at
            readonly property bool headed: root.pins > 0 && (index === 0 || index === root.pins)
            width: ListView.view.width; height: 56 + (headed ? 28 : 0)
            Label { visible: line.headed; x: 6; height: 28; verticalAlignment: Text.AlignVCenter; text: line.index < root.pins ? "Kept" : "Recent"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
            Pick {
                modelData: line.modelData; index: line.index
                anchors.bottom: parent.bottom; width: parent.width; height: 54
                StashTile { x: 6; anchors.verticalCenter: parent.verticalCenter; size: 42; item: line.modelData }
                Label { x: 60; y: 9; width: parent.width - (line.on ? 172 : 92); text: Day.title(line.modelData) }
                Label { x: 60; y: 29; width: parent.width - 92; text: Words.ago(line.modelData.at, Day.now); font.pixelSize: 11; color: Smooth.dim }
                Row { visible: line.on; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    Repeater { model: line.on ? [["Only copy", "edit-copy-symbolic", () => root.copy(line.modelData)], [line.modelData.pinned ? "Unpin" : "Keep", "window-pin-symbolic", () => Day.pin(line.modelData.id)], ["Delete", "edit-delete-symbolic", () => Day.forget(line.modelData.id)]] : []
                        Spot { required property var modelData; name: modelData[0]; tip: name; width: 32; height: 30; onClicked: modelData[2](); Glyph { anchors.centerIn: parent; size: 14; source: parent.modelData[1]; color: parent.name === "Unpin" ? Smooth.accent : Smooth.dim } } } }
                Glyph { visible: !!line.modelData.pinned && !line.on; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } size: 12; source: "window-pin-symbolic"; color: Smooth.accent }
            }
        }
    }
    GridView {
        visible: root.grid
        x: 18; y: 74; width: root.width - 36; height: root.height - 124
        clip: true; boundsBehavior: Flickable.StopAtBounds
        cellWidth: width / 4; cellHeight: 138
        model: root.grid ? root.list : []
        currentIndex: root.at
        delegate: Pick {
            id: cell
            width: GridView.view.cellWidth - 8; height: 132
            Image { x: 6; y: 6; width: parent.width - 12; height: 98; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 360; source: cell.modelData.files[0] }
            Label { x: 8; y: 108; text: Day.title(cell.modelData); font.pixelSize: 11; color: Smooth.dim }
            Label { anchors { right: parent.right; rightMargin: 8 } y: 108; text: Words.ago(cell.modelData.at, Day.now); font.pixelSize: 11; color: Smooth.dim }
            Glyph { visible: !!cell.modelData.pinned; x: 10; y: 10; size: 13; source: "window-pin-symbolic"; color: Smooth.accent }
        }
    }
    Rectangle {     // A closer look
        visible: !root.grid && !!root.item
        anchors.right: parent.right; anchors.rightMargin: 18
        y: 74; width: (root.width - 36) * 0.42; height: root.height - 124; radius: 18; color: Smooth.card
        readonly property string tint: Day.colour(root.item)
        Item {
            id: look
            x: 12; y: 12; width: parent.width - 24; height: parent.height - 96
            Image { visible: !!big.face; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 640; source: big.face }
            Rectangle { visible: parent.parent.tint !== ""; anchors.fill: parent; radius: 12; color: parent.parent.tint || "transparent"; Label { anchors.centerIn: parent; text: root.item?.text.trim() ?? ""; font.pixelSize: 22; font.weight: Font.DemiBold; color: parent.color.hslLightness > 0.55 ? Smooth.accentInk : "#f6f6f8" } }
            StashTile { id: big; visible: !face && root.item?.kind === "files"; anchors.centerIn: parent; size: 96; item: root.item }
            Label {
                visible: !parent.parent.tint && (root.item?.kind === "text" || root.item?.kind === "code")
                readonly property bool brief: (root.item?.text.trim().length ?? 0) <= 90
                anchors.fill: parent; clip: true; wrapMode: Text.Wrap
                text: (root.item?.text ?? "").trim().slice(0, 1600)
                font.pixelSize: brief ? 19 : 13
                horizontalAlignment: brief ? Text.AlignHCenter : Text.AlignLeft; verticalAlignment: brief ? Text.AlignVCenter : Text.AlignTop
            }
        }
        Label { x: 12; width: parent.width - 24; y: parent.height - 76; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: Smooth.dim; text: root.item ? Words.ago(root.item.at, Day.now) + (root.item.kind === "text" && root.item.text.length > 60 ? " · " + root.item.text.replace(/\s/g, "").length + " characters" : root.item.kind === "files" ? " · " + Day.title(root.item) : "") : "" }
        Button { x: 12; y: parent.height - 48; height: 36; width: parent.width - 24 - tools.width - 6; strong: true; name: "Paste"; onClicked: root.paste(root.item) }
        Row {
            id: tools
            anchors { right: parent.right; rightMargin: 12 } y: parent.height - 48
            Repeater {
                model: root.item ? [{ text: "Only copy", icon: "edit-copy-symbolic", run: () => root.copy(root.item), stays: true }].concat(root.extra(root.item)).concat([{ text: "Delete", icon: "edit-delete-symbolic", stays: true, run: () => Day.forget(root.item.id) }]) : []
                Spot { required property var modelData; name: modelData.text; tip: name; width: 34; height: 36; onClicked: { if (!modelData.stays) root.pop.close(); modelData.run(); } Glyph { anchors.centerIn: parent; size: 14; source: parent.modelData.icon; color: Smooth.dim } }
            }
        }
    }
    Row {
        x: 18; y: parent.height - 38; spacing: 7
        Repeater {
            model: ["Enter", "Paste", "Ctrl + Enter", "Only copy", "Ctrl + P", "Keep", "Del", "Delete", "Esc", "Close"]
            Rectangle { required property string modelData; required property int index; width: word.width + (index % 2 ? 11 : 12); height: 20; radius: 6; color: index % 2 ? "transparent" : Smooth.veil(0.12); Label { id: word; anchors.verticalCenter: parent.verticalCenter; x: parent.index % 2 ? 0 : 6; text: parent.modelData; font.pixelSize: 11; color: parent.index % 2 ? Smooth.dim : Smooth.dim } }
        }
    }
    Label { anchors { right: parent.right; rightMargin: 18 } y: parent.height - 36; text: root.list.length + (root.list.length === 1 ? " item" : " items"); font.pixelSize: 11; color: Smooth.dim }
}

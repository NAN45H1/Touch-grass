import QtQuick

// The screenshot just taken: drag it away, draw on it, keep it or bin it
Item {
    id: root
    property var bar; property var pop
    property var what: null
    readonly property real shape: picture.implicitWidth > 0 ? picture.implicitHeight / picture.implicitWidth : 0.6
    implicitWidth: 380
    implicitHeight: 10 + Math.round(Math.max(96, Math.min(250, 360 * shape))) + 8 + 40 + 10
    function report() { return foot.children.filter(c => c.name).map(c => { const p = c.mapToItem(null, 17, 17); return [c.name, Math.round(p.x), Math.round(p.y)]; }); }
    Keys.onEscapePressed: pop.close()
    Rectangle {
        x: 10; y: 10; width: 360; height: parent.height - 68; radius: 18; color: Smooth.well
        Image { id: picture; anchors { fill: parent; margins: 4 } asynchronous: true; fillMode: Image.PreserveAspectFit; source: root.what?.files[0] ?? ""; sourceSize.width: 720 }
        Spot { anchors.fill: parent; glow: false; name: "Draw on it"; onClicked: { root.pop.close(); Shots.draw(root.what); } }
        Item { id: ghost; Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction; Drag.active: puller.active; Drag.mimeData: ({ "text/uri-list": root.what?.files[0] ?? "" }) }
        DragHandler { id: puller; target: null; dragThreshold: 6 }
    }
    Label { x: 18; y: parent.height - 47; text: "Drag it anywhere"; font.weight: Font.DemiBold }
    Label { x: 18; y: parent.height - 28; text: "Copied and saved"; font.pixelSize: 11; color: Smooth.dim }
    Row {
        id: foot
        anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 12 }
        component Tool: Spot { property string icon; property color tone: Smooth.dim; width: 36; height: 36; Glyph { anchors.centerIn: parent; size: 15; source: parent.icon; color: parent.tone } }
        Tool { name: "Draw on it"; icon: "draw-freehand-symbolic"; onClicked: { root.pop.close(); Shots.draw(root.what); } }
        Tool { name: "Show in folder"; icon: "folder-symbolic"; onClicked: { root.pop.close(); Shots.show(root.what); } }
        Tool { readonly property bool on: Day.stash.some(i => i.id === root.what?.id && i.pinned); name: on ? "Unpin" : "Keep"; icon: "window-pin-symbolic"; tone: on ? Smooth.accent : Smooth.dim; onClicked: Day.pin(root.what.id) }
        Tool { name: "Delete"; icon: "edit-delete-symbolic"; onClicked: { const w = root.what; root.pop.close(); Shots.bin(w); } }
    }
}

import QtQuick

// Rows of { text, icon, checked, danger, run }; an empty one is a line
Item {
    id: root
    property var bar; property var pop
    property var what: []
    property int at: -1
    readonly property bool ticks: what.some(r => r.checked !== undefined)
    implicitWidth: Math.max(120, Math.min(320, list.widest)) + 68
    implicitHeight: list.height + 14
    function choose(row) { pop.close(); row.run(); }
    function step(by) { let i = at; do { i = (i + by + what.length) % what.length; } while (!what[i].text); at = i; }
    function report() { return what.map((r, i) => { const o = rows.itemAt(i), p = o.mapToItem(null, o.width / 2, o.height / 2); return [r.text ?? "", Math.round(p.x), Math.round(p.y)]; }); }
    Keys.onEscapePressed: pop.close()
    Keys.onDownPressed: step(1)
    Keys.onUpPressed: { if (at < 0) at = 0; step(-1); }
    Keys.onReturnPressed: if (at >= 0) choose(what[at])
    Keys.onEnterPressed: if (at >= 0) choose(what[at])
    Column {
        id: list
        x: 7; y: 7
        width: parent.width - 14
        property real widest: 0
        Repeater {
            id: rows
            model: root.what
            Item {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: modelData.text ? 34 : 9
                Rectangle { visible: !row.modelData.text; anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16; height: 1; color: Smooth.veil(0.09) }
                Rectangle { visible: root.at === row.index; anchors.fill: parent; radius: 11; color: Smooth.light ? "black" : "white"; opacity: 0.08 }
                Spot {
                    visible: !!row.modelData.text
                    anchors.fill: parent
                    name: row.modelData.text ?? ""
                    glow: false
                    onHoveredChanged: if (hovered) root.at = row.index
                    onClicked: root.choose(row.modelData)
                    Accessible.role: row.modelData.checked === undefined ? Accessible.MenuItem : Accessible.CheckBox
                    Accessible.checked: row.modelData.checked ?? false
                    Glyph { x: 11; anchors.verticalCenter: parent.verticalCenter; size: 15; color: row.modelData.danger ? Smooth.bad : row.modelData.checked ? Smooth.accent : Smooth.dim
                        source: row.modelData.checked ? "checkmark-symbolic" : row.modelData.icon ?? "" }
                    Label { x: 39; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48; text: row.modelData.text ?? ""; color: row.modelData.danger ? Smooth.bad : Smooth.ink
                        Component.onCompleted: list.widest = Math.max(list.widest, implicitWidth) }
                }
            }
        }
    }
}

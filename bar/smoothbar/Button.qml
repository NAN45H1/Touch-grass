import QtQuick

// A labelled button; `strong` for the one that matters
Spot {
    id: root
    property bool strong: false
    property bool flat: false
    property string icon
    width: row.width + 24; height: 34
    Rectangle { z: -2; anchors.fill: parent; radius: Math.min(height / 2, 14); color: root.strong ? Smooth.accent : root.flat ? "transparent" : Smooth.veil(0.12) }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Glyph { visible: root.icon !== ""; size: 14; source: root.icon; color: root.strong ? Smooth.accentInk : Smooth.ink; anchors.verticalCenter: parent.verticalCenter }
        Label { text: root.name; font.weight: Font.DemiBold; color: root.strong ? Smooth.accentInk : root.flat ? Smooth.dim : Smooth.ink }
    }
}

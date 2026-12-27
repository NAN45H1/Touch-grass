import QtQuick

// One line to type in
Rectangle {
    id: root
    property string hint
    property string icon
    property alias text: input.text
    property alias input: input
    property bool bare: false
    signal done()
    height: 36; radius: Math.min(height / 2, 14)
    color: bare ? "transparent" : input.activeFocus ? Smooth.veil(0.17) : Smooth.well
    Glyph { id: glyph; visible: root.icon !== ""; x: root.bare ? 0 : 14; anchors.verticalCenter: parent.verticalCenter; size: 15; source: root.icon; color: Smooth.dim }
    TextInput {
        id: input
        anchors { left: root.icon ? glyph.right : parent.left; leftMargin: root.icon ? 8 : 14; right: parent.right; rightMargin: root.bare ? 0 : 14; verticalCenter: parent.verticalCenter }
        color: Smooth.ink; selectionColor: Qt.alpha(Smooth.accent, 0.35); selectedTextColor: Smooth.ink
        font { pixelSize: 13; family: Smooth.family }
        clip: true; selectByMouse: true; activeFocusOnTab: true
        maximumLength: 2000
        Accessible.name: root.hint
        onAccepted: root.done()
        Label { visible: !input.text; text: root.hint; color: Smooth.dim; font.pixelSize: 13; width: parent.width }
    }
}

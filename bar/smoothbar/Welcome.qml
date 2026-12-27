import QtQuick
import Quickshell

// The first run: three short steps and nothing else
FloatingWindow {
    id: root
    property int step: 0
    title: "Welcome to Smoothbar"
    implicitWidth: 520 * Smooth.cfg.size; implicitHeight: 400 * Smooth.cfg.size
    minimumSize: Qt.size(implicitWidth, implicitHeight); maximumSize: minimumSize
    color: Smooth.sheet
    function report() { const all = [], walk = i => { if (!i.visible) return; if (i instanceof Spot) { const p = i.mapToItem(null, i.width / 2, i.height / 2); all.push([i.name, Math.round(p.x), Math.round(p.y)]); } for (const c of i.children) walk(c); }; walk(frame); return { step: step, spots: all }; }
    component Head: Column { property string title; property string sub; spacing: 6; bottomPadding: 14; Label { text: parent.title; font.pixelSize: 24; font.weight: Font.DemiBold } Label { text: parent.sub; color: Smooth.dim } }
    component Two: Row { id: two; property string key; property var options; width: parent.width; spacing: 6
        Repeater { model: two.options
            Spot { required property var modelData; readonly property bool on: Smooth.cfg[two.key] === modelData[1]; name: modelData[0]; width: (two.width - 6 * (two.options.length - 1)) / two.options.length; height: 42; onClicked: Smooth.cfg[two.key] = modelData[1]
                Accessible.role: Accessible.RadioButton; Accessible.checked: on
                Rectangle { anchors.fill: parent; radius: 14; color: parent.on ? Qt.alpha(Smooth.accent, 0.24) : Smooth.card; border.width: parent.on ? 1.5 : 0; border.color: Smooth.accent }
                Label { anchors.centerIn: parent; text: parent.name; font.weight: parent.on ? Font.DemiBold : Font.Normal } } } }
    Item {
        id: frame
        x: 34 * scale; y: 30 * scale; width: 452; height: 340; scale: Smooth.cfg.size; transformOrigin: Item.TopLeft
        Column { visible: root.step === 0; width: parent.width
            Grid { columns: 2; spacing: 4; bottomPadding: 18; Repeater { model: 4; Rectangle { required property int index; width: 20; height: 20; radius: 8; color: index % 3 ? Qt.tint(Smooth.accent, Qt.alpha(Smooth.ink, 0.55)) : Smooth.accent } } }
            Head { title: "This is Smoothbar"; sub: "" }
            Label { width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone; font.pixelSize: 14; color: Smooth.dim; bottomPadding: 20; text: "A floating bar, and one pill in the middle that turns into whatever you need: music, search, notes, a timer." }
            Repeater { model: [["search-symbolic", "The four dots open Start and search"], ["security-high-symbolic", "No account, no tracking, everything stays on this computer"], ["configure-symbolic", "Right-click the bar to change anything"]]
                Item { required property var modelData; width: 400; height: 30; Glyph { y: 7; size: 16; source: parent.modelData[0]; color: Smooth.accent } Label { x: 32; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1] } } } }
        Column { visible: root.step === 1; width: parent.width; spacing: 8
            Head { title: "How should it look?"; sub: "You can change all of this later in settings." }
            Label { text: "Theme"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
            Two { key: "theme"; options: [["Dark", "dark"], ["Light", "light"], ["Like KDE", "auto"]] }
            Label { topPadding: 8; text: "Place on the screen"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
            Two { key: "edge"; options: [["Bottom", "bottom"], ["Top", "top"]] } }
        Column { visible: root.step === 2; width: parent.width
            Head { title: "What should be on it?"; sub: "Weather, GitHub and AI limits are set up in settings." }
            Repeater { model: ["disk", "memory", "cpu", "network", "screen"]
                Item { required property string modelData; width: parent.width; height: 38
                    Label { anchors.verticalCenter: parent.verticalCenter; text: Smooth.extras[parent.modelData]; font.weight: Font.DemiBold }
                    Switch { anchors { right: parent.right; verticalCenter: parent.verticalCenter } name: Smooth.extras[parent.modelData]; on: Smooth.cfg.order.includes(parent.modelData); onClicked: Smooth.flipExtra(parent.modelData) } } } }
        Row { anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 14 } spacing: 7; Repeater { model: 3; Rectangle { required property int index; width: root.step === index ? 21 : 7; height: 7; radius: 3.5; color: root.step === index ? Smooth.accent : Smooth.veil(0.12) } } }
        Row { anchors { right: parent.right; bottom: parent.bottom } spacing: 6
            Button { visible: root.step > 0; flat: true; name: "Back"; onClicked: root.step-- }
            Button { strong: true; name: root.step < 2 ? "Continue" : "Start"; onClicked: if (root.step < 2) root.step++; else Smooth.cfg.welcomed = true } }
    }
}

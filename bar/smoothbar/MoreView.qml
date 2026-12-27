import QtQuick
import org.kde.kirigami as Kirigami

// Apps that found no place on the bar
Item {
    id: root
    property var bar; property var pop
    property var what: null     // The apps island
    readonly property int count: Math.max(1, what.count - what.fit)
    implicitWidth: Math.min(count, 5) * 84 + 24
    implicitHeight: Math.ceil(count / 5) * 86 + 24
    Keys.onEscapePressed: pop.close()
    function report() { return []; }
    Grid {
        x: 12; y: 12
        columns: 5
        Repeater {
            model: root.count
            Spot {
                id: spot
                required property int index
                readonly property var app: root.what.taskAt(root.what.fit + index)
                name: app?.model.display ?? ""
                width: 84; height: 86
                onClicked: mouse => { const a = app; root.pop.close(); mouse.button === Qt.RightButton ? a.menu() : a.press(); }
                Kirigami.Icon { source: spot.app?.icon; width: 36; height: 36; y: 14; anchors.horizontalCenter: parent.horizontalCenter }
                Rectangle { visible: (spot.app?.windows ?? 0) > 0; width: 4; height: 3.4; radius: 1.7; y: 54; anchors.horizontalCenter: parent.horizontalCenter; color: spot.app?.alert ? Smooth.warn : Smooth.faint }
                Label { y: 61; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; text: spot.app?.model.AppName || spot.name }
            }
        }
    }
}

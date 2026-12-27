import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TM

// All windows of one app, as live pictures
Item {
    id: root
    property var bar; property var pop
    property var what: null     // Its place on the bar
    readonly property string url: what?.url ?? ""
    readonly property int count: Math.max(1, what?.windows ?? 1)
    readonly property var player: Smooth.playerOf(url)
    onWhatChanged: if (!what) pop.close()
    Connections { target: root.what; function onWindowsChanged() { if (!root.what.windows && !root.bar.hauling) root.pop.close(); } }
    implicitWidth: Math.min(count, 4) * 236 + 20
    implicitHeight: Math.min(Math.ceil(count / 4) * 176 + 20 + (player ? 44 : 0), bar.tall - 90)
    function report() { return [...Array(tiles.count).keys()].map(i => tiles.itemAt(i)).filter(t => t?.visible).map(t => { const p = t.mapToItem(null, 115, 85); return [t.model.display, Math.round(p.x), Math.round(p.y), t.live]; }); }
    Grid {
        x: 13; y: 13
        columns: 4; spacing: 6
        Repeater {
            id: tiles
            model: Smooth.windows
            Rectangle {
                id: tile
                required property var model
                required property int index
                readonly property bool live: picture.live
                visible: String(model.LauncherUrlWithoutIcon) === root.url && (!root.what?.here.length || Smooth.spotOf(model.ScreenGeometry) === root.bar.spot)
                width: 230; height: 170; radius: 15
                color: model.IsActive ? Qt.alpha(Smooth.accent, 0.18) : "transparent"
                function at() { return Smooth.windows.makeModelIndex(index); }
                Spot {
                    anchors.fill: parent
                    name: tile.model.display ?? ""
                    onClicked: mouse => { if (mouse.button === Qt.MiddleButton) Smooth.windows.requestClose(tile.at()); else { Smooth.windows.requestActivate(tile.at()); root.pop.close(); } }
                }
                // Pulled out of here, the window goes where it is let go
                DragHandler { id: puller; target: null; dragThreshold: 8
                    property point grip
                    function go() { const p = centroid.scenePosition; root.bar.haul(tile.model, grip, p); }
                    onActiveChanged: if (active) { const p = centroid.pressPosition; grip = Qt.point(p.x, p.y); go(); } else if (root.bar.hauling) root.bar.unload()
                    onCentroidChanged: if (active && root.bar.hauling) go() }
                Label { x: 10; y: 4; width: parent.width - 46; height: 28; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12; text: tile.model.display ?? "" }
                Spot { name: "Close " + (tile.model.display ?? ""); x: parent.width - 30; y: 6; width: 24; height: 24; onClicked: Smooth.windows.requestClose(tile.at())
                    Glyph { anchors.centerIn: parent; size: 13; source: "window-close-symbolic"; color: Smooth.dim } }
                Rectangle {
                    id: shot
                    x: 8; y: 34; width: 214; height: 128; radius: 9
                    color: Smooth.card
                    clip: true
                    Kirigami.Icon { anchors.centerIn: parent; width: 40; height: 40; visible: !cover.visible && !tile.live; source: root.what?.icon }
                    Cover { id: cover; anchors.centerIn: parent; size: 104; radius: 10; player: root.player; visible: tile.model.IsMinimized === true && !!root.player?.trackArtUrl }
                    LivePicture { id: picture; model: tile.model; visible: tile.visible }
                }
            }
        }
    }
    Transport { visible: !!root.player; player: root.player; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 } }
}

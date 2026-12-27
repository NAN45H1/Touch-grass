// SPDX-License-Identifier: MIT
import QtCore
import QtQuick
import QtQuick.Window
import QtMultimedia
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TM
import org.kde.plasma.private.battery
import org.kde.plasma.workspace.dbus as DBus

WallpaperItem {
    id: root
    readonly property var cfg: root.configuration
    property bool locked: false
    property bool desktopShown: false       // Windows+D
    readonly property bool hidden: cfg.Covered && windows.covering > 0 && !desktopShown
    readonly property bool saving: cfg.Battery && power.hasInternalBatteries && !power.pluggedIn
    readonly property bool rest: cfg.Frozen || locked || hidden || saving

    function url(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""; }

    Rectangle { anchors.fill: parent; color: "#18340a" }
    // Also what is seen until the video's first frame, or if it can't be played
    Image {
        anchors.fill: parent
        source: root.url(root.cfg.Picture)
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        asynchronous: true
    }
    VideoOutput { id: screen; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; visible: root.cfg.Video !== "" && player.error === MediaPlayer.NoError }
    MediaPlayer {
        id: player
        source: root.url(root.cfg.Video)
        videoOutput: screen
        audioOutput: root.cfg.Sound ? sound : null
        loops: MediaPlayer.Infinite
        onSourceChanged: root.follow()
        onErrorOccurred: (error, text) => console.warn("Wallpapers:", source, text)
    }
    AudioOutput { id: sound }
    function follow() { if (player.source.toString() === "") return; if (rest) player.pause(); else player.play(); }
    onRestChanged: follow()
    Component.onCompleted: follow()

    // Night: a dark layer is the same as less contrast, and costs nothing
    Rectangle { anchors.fill: parent; color: "black"; opacity: root.cfg.Dim / 100; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 600 } } }

    // The widgets read this: their glass is made from the still, and they rest together with the wallpaper
    readonly property string report: [Screen.name, rest, cfg.Picture, cfg.Dim].join("\n")
    onReportChanged: Qt.callLater(tell)
    function tell() {
        if (!Screen.name) return;
        note.setValue(Screen.name + "/rest", rest);
        note.setValue(Screen.name + "/still", cfg.Picture);
        note.setValue(Screen.name + "/dim", cfg.Dim);
        note.sync();
    }
    Settings { id: note; location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/wallpapers/now.ini" }

    BatteryControlModel { id: power }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.freedesktop.ScreenSaver"
        path: "/ScreenSaver"
        iface: "org.freedesktop.ScreenSaver"
        function dbusActiveChanged(active) { root.locked = Boolean(active?.value ?? active); }
    }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.KWin"
        path: "/KWin"
        iface: "org.kde.KWin"
        function dbusshowingDesktopChanged(showing) { root.desktopShown = Boolean(showing?.value ?? showing); }
    }
    TM.VirtualDesktopInfo { id: desktops }
    TM.ActivityInfo { id: activities }
    TM.TasksModel {
        id: tasks
        groupMode: TM.TasksModel.GroupDisabled
        filterByScreen: true
        filterByVirtualDesktop: true
        filterByActivity: true
        screenGeometry: Qt.rect(root.Screen.virtualX, root.Screen.virtualY, root.Screen.width, root.Screen.height)
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
    }
    // shortcut: two windows side by side don't count as covering, compare their geometry if that matters
    Instantiator {
        id: windows
        property int covering: 0
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property bool covers: model.IsWindow === true && model.IsMinimized !== true && (model.IsMaximized === true || model.IsFullScreen === true)
            onCoversChanged: windows.covering += covers ? 1 : -1
            Component.onDestruction: if (covers) windows.covering--
        }
    }
}

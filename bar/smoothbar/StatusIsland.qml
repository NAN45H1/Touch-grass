import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets

Island {
    id: root
    required property var bar
    readonly property real slim: row.width + 12
    width: slim + (bar.pads.status ?? 0)
    component Part: Spot {
        height: 32
        deep: true
        anchors.verticalCenter: parent?.verticalCenter
        loose: 9
        onDragged: x => { root.bar.quiet(); root.bar.carry("status", x); }
        onDropped: root.bar.drop("status")
    }
    function middle() { return bar.at(quick); }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.bar.barMenu(root) }
    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        Repeater {
            model: SystemTray.items.values.filter(i => i.status !== Status.Passive && Smooth.onBar(i))
            Part {
                id: icon
                required property var modelData
                name: Smooth.trayName(modelData)
                tip: name
                width: 30
                onClicked: mouse => Smooth.trayPress(modelData, mouse, icon, root.bar)
                onWheel: steps => modelData.scroll(steps * 120, false)
                IconImage { anchors.centerIn: parent; implicitSize: 18; source: icon.modelData.icon }
            }
        }
        Part {
            visible: !!Feeds.weather
            name: "Weather"
            tip: Feeds.weather ? Feeds.town.name + ": " + Feeds.weather.sky : ""
            width: sky.width + 18
            onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.barMenu(root) : root.bar.show("weather", root.bar.at(sky))
            Row {
                id: sky
                anchors.centerIn: parent
                spacing: 5
                Picture { size: 18; source: Feeds.weather ? Feeds.skyIcon(Feeds.weather.sky, Feeds.weather.day) : "" }
                Label { text: Feeds.degrees(Feeds.weather?.temp ?? 0); anchors.verticalCenter: parent.verticalCenter }
            }
        }
        Part {
            name: "Volume and battery"
            tip: (Smooth.sound ? "Volume " + Math.round(Smooth.sound.volume * 100) + "%" : "No sound output") + (battery.visible ? "  ·  Battery " + battery.text : "")
            width: quick.width + 18
            onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.barMenu(root) : root.bar.quick()
            onWheel: steps => Smooth.louder(steps * 0.05)
            Row {
                id: quick
                anchors.centerIn: parent
                spacing: 6
                Glyph { visible: Smooth.listeners.length > 0; size: 15; source: "audio-input-microphone-symbolic"; color: Smooth.warn }
                Glyph { size: 16; source: Smooth.volumeIcon }
                Glyph { size: 17; visible: battery.visible; source: UPower.displayDevice?.iconName ?? "" }
                Label { id: battery; visible: UPower.displayDevice?.isLaptopBattery ?? false; text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"; color: Smooth.dim; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        Part {
            visible: Smooth.cfg.showTime
            name: "Clock"
            tip: Qt.formatDateTime(Smooth.clock.date, "dddd, d MMMM yyyy")
            width: time.width + 18
            onClicked: mouse => mouse.button === Qt.RightButton ? root.bar.barMenu(root) : root.bar.home(true)
            Row {
                id: time
                anchors.centerIn: parent
                spacing: 7
                Label { text: Qt.formatDateTime(Smooth.clock.date, "ddd d"); color: Smooth.dim }
                Label { text: Smooth.time(Smooth.clock.date); font.weight: Font.DemiBold }
            }
        }
    }
}

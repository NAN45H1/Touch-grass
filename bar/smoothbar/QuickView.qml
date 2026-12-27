import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets
import "words.js" as Words

// Quick settings: what the status island opens
Item {
    id: root
    property var bar; property var pop
    property var what: null
    property string page: typeof what === "string" ? what : ""            // "", "wifi", "bluetooth", "sound", "power", "tray"
    property bool mixer: false
    implicitWidth: 384
    implicitHeight: Math.min(bar.tall - 80, 32 + (page === "" ? main.height : page === "sound" ? Math.min(588, 48 + soundPage.height) : page === "power" ? 48 + powerPage.height : page === "tray" ? Math.min(468, 48 + tray.length * 46) : 408))
    Keys.onEscapePressed: page ? page = "" : pop.close()
    function report() {
        const all = [], walk = i => { if (!i.visible) return; if (i instanceof Spot || i instanceof Field || i instanceof Slide) { const p = i.mapToItem(null, i.width / 2, i.height / 2); all.push([i.name || i.hint, Math.round(p.x), Math.round(p.y)]); } for (const c of i.children) walk(c); };
        walk(root);
        return { page: page, spots: all };
    }
    function done(run) { pop.close(); run(); }
    function settings(name) { done(() => Smooth.run(["systemsettings", "kcm_" + name])); }

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type !== DeviceType.Wifi && d.connected) ?? null
    readonly property var here: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var radio: Bluetooth.defaultAdapter
    readonly property var gadgets: Bluetooth.devices.values.filter(d => d.paired || d.bonded).sort((a, b) => b.connected - a.connected)
    readonly property var battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice : null
    readonly property var tray: SystemTray.items.values
    readonly property var modes: ["Power saver", "Balanced", "Performance"]
    readonly property string remaining: { const s = battery ? UPower.onBattery ? battery.timeToEmpty : battery.timeToFull : 0; return s > 0 ? (s >= 3600 ? Math.floor(s / 3600) + " h " : "") + Math.floor(s / 60) % 60 + " min" : ""; }
    function nameOf(node) { return node?.description || node?.nickname || node?.name || ""; }
    // Looks for networks only while the list is on screen
    Binding { target: root.wifi; property: "scannerEnabled"; value: true; when: root.page === "wifi" && !!root.wifi; restoreMode: Binding.RestoreBindingOrValue }

    component Head: Item {
        property string title
        default property alias extra: side.data
        width: parent.width; height: 48
        Tool { name: "Back"; icon: "go-previous-symbolic"; width: 32; height: 32; y: 2; onClicked: root.page = "" }
        Label { x: 42; y: 9; text: parent.title; font.pixelSize: 15; font.weight: Font.DemiBold }
        Row { id: side; anchors.right: parent.right; y: 5 }
    }
    component Tool: Spot { property string icon; width: 36; height: 36; Glyph { anchors.centerIn: parent; size: 15; source: parent.icon; color: Smooth.dim } }
    component Small: Label { height: 28; x: 4; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12; font.weight: Font.DemiBold; color: Smooth.dim }
    // The left part switches, the arrow leads further
    component Wide: Rectangle {
        id: tile
        property string icon; property string title; property string sub; property bool on; property string to
        signal pressed()
        width: 172; height: 62; radius: 17
        color: on ? Qt.alpha(Smooth.leaf, 0.24) : Smooth.card
        Spot { width: parent.width - 32; height: parent.height; name: tile.title + ": " + tile.sub; Accessible.role: Accessible.CheckBox; Accessible.checked: tile.on; onClicked: tile.pressed() }
        Rectangle { x: 11; y: 13; width: 36; height: 36; radius: 18; color: tile.on ? Smooth.leaf : Smooth.veil(0.12); Glyph { anchors.centerIn: parent; size: 16; source: tile.icon; color: tile.on ? Smooth.accentInk : Smooth.ink } }
        Label { x: 57; y: 13; width: 84; text: tile.title; font.weight: Font.DemiBold }
        Label { x: 57; y: 32; width: 84; text: tile.sub; font.pixelSize: 12; color: tile.on ? Smooth.ink : Smooth.dim }
        Spot { visible: tile.to !== ""; x: parent.width - 32; width: 32; height: parent.height; name: tile.title + ": more"; onClicked: root.page = tile.to; Glyph { anchors.centerIn: parent; size: 12; source: "go-next-symbolic"; color: Smooth.dim } }
    }
    component Choice: Rectangle {
        id: line
        property string text; property bool on
        signal chosen()
        width: parent.width; height: 40; radius: 12
        color: on ? Qt.alpha(Smooth.leaf, 0.22) : Smooth.card
        Spot { anchors.fill: parent; name: line.text; Accessible.role: Accessible.RadioButton; Accessible.checked: line.on; onClicked: line.chosen() }
        Label { x: 14; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: line.text; font.weight: line.on ? Font.DemiBold : Font.Normal }
        Glyph { visible: line.on; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } size: 13; source: "checkmark-symbolic"; color: Smooth.leaf }
    }
    // Every app that makes sound; two streams of one app are two lines
    component Mixer: Column {
        width: parent.width
        Label { visible: !Smooth.playersOfSound.length; x: 4; height: 40; verticalAlignment: Text.AlignVCenter; text: "Nothing is playing"; color: Smooth.dim }
        Repeater {
            model: Smooth.playersOfSound
            Item {
                id: app
                required property var modelData
                readonly property var audio: modelData.audio
                readonly property string title: modelData.properties["application.name"] || root.nameOf(modelData)
                width: parent.width; height: 56
                Picture { x: 4; y: 12; size: 30; source: modelData.properties["application.icon-name"] || (Smooth.apps.find(a => a.name.toLowerCase().startsWith(app.title.toLowerCase()) || a.id.toLowerCase().includes((app.modelData.properties["application.process.binary"] || "?").toLowerCase()))?.icon ?? "audio-volume-high"); opacity: app.audio?.muted ? 0.4 : 1 }
                Spot { x: 4; y: 12; width: 30; height: 30; name: (app.audio?.muted ? "Unmute " : "Mute ") + app.title; onClicked: app.audio.muted = !app.audio.muted }
                Label { x: 46; y: 8; width: parent.width - 110; text: app.title; font.pixelSize: 12; font.weight: Font.DemiBold }
                Label { anchors { right: parent.right; rightMargin: 4 } y: 9; text: app.audio?.muted ? "Muted" : Math.round((app.audio?.volume ?? 0) * 100) + "%"; font.pixelSize: 11; color: Smooth.dim }
                Slide { x: 46; y: 27; width: parent.width - 50; height: 20; name: app.title; value: app.audio?.muted ? 0 : app.audio?.volume ?? 0; onMoved: to => { app.audio.muted = false; app.audio.volume = to; } }
            }
        }
    }

    Column {
        id: main
        visible: root.page === ""
        x: 16; y: 16; width: 352
        Grid {
            columns: 2; spacing: 8
            Wide {
                title: root.wifi || !root.wired ? "Wi-Fi" : "Network"; to: root.wifi ? "wifi" : ""
                on: root.wifi ? Networking.wifiEnabled : !!root.wired
                icon: on ? Smooth.wifiIcon(root.here?.signalStrength ?? 1) : "network-wireless-disconnected-symbolic"
                sub: root.wifi ? !on ? "Off" : root.here?.name ?? (root.wired ? "Cable" : "Not connected") : root.wired ? "Cable" : "Not connected"
                onPressed: if (root.wifi) Networking.wifiEnabled = !Networking.wifiEnabled; else root.settings("networkmanagement")
            }
            Wide {
                title: "Bluetooth"; to: root.radio ? "bluetooth" : ""; on: root.radio?.enabled ?? false; icon: on ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
                sub: !root.radio ? "Not available" : !on ? "Off" : root.gadgets.find(d => d.connected)?.name ?? "On"
                onPressed: if (root.radio) root.radio.enabled = !root.radio.enabled
            }
            Wide {
                title: "Sound"; to: "sound"; on: !!Smooth.sound && !Smooth.sound.muted; icon: Smooth.volumeIcon
                sub: Smooth.outputName(Pipewire.defaultAudioSink) || "No output"
                onPressed: if (Smooth.sound) Smooth.sound.muted = !Smooth.sound.muted
            }
            Wide { title: "Power"; to: "power"; on: PowerProfiles.profile === PowerProfile.PowerSaver; icon: on ? "battery-profile-powersave-symbolic" : "speedometer-symbolic"; sub: root.modes[PowerProfiles.profile]; onPressed: root.page = "power" }
        }
        Item { width: 1; height: 12 }
        Slide { visible: News.bright >= 0; width: parent.width; name: "Brightness"; icon: "brightness-high-symbolic"; value: Math.max(0, News.bright); onMoved: to => News.setBright(to) }
        Item { visible: News.bright >= 0; width: 1; height: 6 }
        Item {
            width: parent.width; height: 38
            Slide { width: parent.width - 44; name: "Volume"; icon: Smooth.volumeIcon; value: Smooth.sound?.muted ? 0 : Smooth.sound?.volume ?? 0; onMoved: to => { if (Smooth.sound) { Smooth.sound.muted = false; Smooth.sound.volume = to; } } }
            Tool { name: "Volume mixer"; tip: name; anchors.right: parent.right; icon: root.mixer ? "go-up-symbolic" : "go-down-symbolic"; onClicked: root.mixer = !root.mixer }
        }
        Item { width: 1; height: 10 }
        Item {      // The mixer takes the place of the tiles, so nothing moves away from the pointer
            width: parent.width; height: 152
            Grid {
                visible: !root.mixer
                columns: 4; spacing: 8
                Repeater {
                    model: [
                        ["Quiet", "notifications-disabled-symbolic", Smooth.cfg.quiet, () => Smooth.cfg.quiet = !Smooth.cfg.quiet],
                        ["Focus", "chronometer-symbolic", Day.focusing, () => Day.focusing ? Day.stop() : Day.start(Smooth.cfg.focusMinutes * 60, true)],
                        ["Screenshot", "camera-photo-symbolic", false, () => root.done(() => Shots.take())],
                        ["Colours", "color-picker-symbolic", false, () => root.done(() => Shots.colour())],
                        ["Clipboard", "edit-paste-symbolic", false, () => root.bar.clips()],
                        ["Night light", "redshift-status-on-symbolic", false, () => root.settings("nightlight")],
                        ["Access", "preferences-desktop-accessibility-symbolic", false, () => root.settings("access")]
                    ].concat(Smooth.grass ? [] : [["Dark", "weather-clear-night-symbolic", !Smooth.light, () => Smooth.cfg.theme = Smooth.light ? "dark" : "light"]])     // Touch grass follows the desktop's own switch
                    Rectangle {
                        id: little
                        required property var modelData
                        readonly property bool on: modelData[2]
                        width: 82; height: 66; radius: 15; color: on ? Smooth.leaf : Smooth.card
                        Spot { anchors.fill: parent; name: little.modelData[0]; onClicked: little.modelData[3]() }
                        Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 13; size: 17; source: little.modelData[1]; color: little.on ? Smooth.accentInk : Smooth.ink }
                        Label { x: 3; y: 41; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; text: little.modelData[0]; color: little.on ? Smooth.accentInk : Smooth.ink }
                    }
                }
            }
            Flickable { visible: root.mixer; anchors.fill: parent; anchors.bottomMargin: 8; clip: true; contentHeight: mixing.height; boundsBehavior: Flickable.StopAtBounds; Mixer { id: mixing } }
        }
        Item {
            visible: root.tray.length > 0
            width: parent.width; height: 32
            Small { text: "In the background"; height: 32 }
            Button { name: "Pin icons"; icon: "window-pin-symbolic"; height: 28; anchors.right: parent.right; onClicked: root.page = "tray" }
        }
        Grid {
            visible: root.tray.length > 0
            columns: 8
            Repeater {
                model: root.tray
                Spot {
                    id: icon
                    required property var modelData
                    name: Smooth.trayName(modelData); tip: name
                    width: 44; height: 42
                    onClicked: mouse => Smooth.trayPress(modelData, mouse, icon, root.bar)
                    IconImage { anchors.centerIn: parent; implicitSize: 18; source: icon.modelData.icon }
                }
            }
        }
        Item { width: 1; height: 8 }
        Item {
            width: parent.width; height: 36
            Row {
                spacing: 6; height: parent.height
                Glyph { visible: !!root.battery || Smooth.listeners.length > 0; size: 17; anchors.verticalCenter: parent.verticalCenter; source: Smooth.listeners.length ? "audio-input-microphone-symbolic" : root.battery?.iconName ?? ""; color: Smooth.listeners.length ? Smooth.warn : Smooth.ink }
                Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 184); font.pixelSize: 12; color: Smooth.dim
                    text: Smooth.listeners.length ? Smooth.listeners[0] + " is listening" : root.battery ? Math.round(root.battery.percentage * 100) + "%" + (root.remaining ? " · " + root.remaining : "") : "" }
            }
            Row {
                anchors.right: parent.right
                Tool { name: "Home: calendar, timer and notifications"; icon: "view-calendar-symbolic"; onClicked: root.done(() => root.bar.home(true)) }
                Tool { name: "Lock"; icon: "system-lock-screen-symbolic"; onClicked: root.done(() => Smooth.run(["loginctl", "lock-session"])) }
                Tool { name: "System Settings"; icon: "configure-symbolic"; onClicked: root.done(() => Smooth.run(["systemsettings"])) }
                Tool { id: off; name: "Power"; icon: "system-shutdown-symbolic"; onClicked: root.bar.powerMenu(off) }
            }
        }
    }

    Item {
        visible: root.page === "wifi"
        anchors { fill: parent; margins: 16 }
        Head { title: "Wi-Fi"; Tool { visible: Networking.wifiEnabled; name: "Refresh"; tip: name; icon: "view-refresh-symbolic"; width: 32; height: 32; y: -3; onClicked: Smooth.run(["nmcli", "device", "wifi", "rescan"]) } Switch { name: "Wi-Fi"; on: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled } }
        Label { visible: !Networking.wifiEnabled || !nets.count; anchors.centerIn: parent; text: Networking.wifiEnabled ? "Looking for networks…" : "Wi-Fi is off"; color: Smooth.dim }
        ListView {
            id: nets
            property var asking: null
            property var failed: null
            visible: Networking.wifiEnabled
            anchors { fill: parent; topMargin: 48; bottomMargin: 46 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: [...(root.wifi?.networks.values ?? [])].filter(n => n.name).sort((a, b) => b.connected - a.connected || b.signalStrength - a.signalStrength)
            delegate: Item {
                id: net
                required property var modelData
                readonly property bool asks: nets.asking === modelData
                readonly property bool open: modelData.security === WifiSecurityType.Open
                readonly property bool simple: [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(modelData.security)
                width: nets.width; height: asks ? 94 : 48
                Connections { target: net.modelData; function onConnectionFailed() { nets.failed = net.modelData; if (net.simple) nets.asking = net.modelData; } }
                Spot {
                    width: parent.width; height: 46; name: net.modelData.name
                    onClicked: {
                        const n = net.modelData;
                        nets.failed = null;
                        if (n.connected) n.disconnect();
                        else if (n.known || net.open) n.connect();
                        else if (net.simple) nets.asking = net.asks ? null : n;
                        else root.settings("networkmanagement");      // Company networks need more than a password
                    }
                }
                Glyph { x: 12; y: 15; size: 16; source: Smooth.wifiIcon(net.modelData.signalStrength); color: net.modelData.connected ? Smooth.leaf : Smooth.ink }
                Label { x: 44; y: state.visible ? 5 : 14; width: parent.width - 80; text: net.modelData.name; font.weight: net.modelData.connected ? Font.DemiBold : Font.Normal }
                Label { id: state; x: 44; y: 24; font.pixelSize: 11; visible: text !== ""; color: nets.failed === net.modelData ? Smooth.warn : Smooth.dim; text: net.modelData.connected ? "Connected" : net.modelData.stateChanging ? "Connecting…" : nets.failed === net.modelData ? "Could not connect" : "" }
                Glyph { visible: !net.open; anchors { right: parent.right; rightMargin: 12 } y: 17; size: 12; source: "object-locked-symbolic"; color: Smooth.faint }
                Field { id: secret; visible: net.asks; y: 50; width: parent.width - 98; hint: "Password"; input.echoMode: TextInput.Password; onVisibleChanged: if (visible) input.forceActiveFocus(); onDone: join.clicked(null) }
                Button { id: join; visible: net.asks; y: 51; anchors.right: parent.right; width: 90; strong: true; name: "Connect"; onClicked: if (secret.text.length >= 8) { net.modelData.connectWithPsk(secret.text); secret.text = ""; nets.asking = null; } }
            }
        }
        Button { anchors.bottom: parent.bottom; width: parent.width; height: 36; name: "Network settings"; onClicked: root.settings("networkmanagement") }
    }
    Item {
        visible: root.page === "bluetooth"
        anchors { fill: parent; margins: 16 }
        Head { title: "Bluetooth"; Switch { name: "Bluetooth"; on: root.radio?.enabled ?? false; onClicked: if (root.radio) root.radio.enabled = !root.radio.enabled } }
        Label { visible: !root.radio?.enabled || !root.gadgets.length; anchors.centerIn: parent; text: root.radio?.enabled ? "No paired devices" : "Bluetooth is off"; color: Smooth.dim }
        ListView {
            visible: root.radio?.enabled ?? false
            anchors { fill: parent; topMargin: 48; bottomMargin: 46 }
            clip: true
            model: root.gadgets
            delegate: Spot {
                id: gadget
                required property var modelData
                name: modelData.name; width: ListView.view.width; height: 48
                onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; source: "network-bluetooth-symbolic"; color: gadget.modelData.connected ? Smooth.leaf : Smooth.dim }
                Label { x: 44; y: 6; width: parent.width - 100; text: gadget.name; font.weight: Font.DemiBold }
                Label { x: 44; y: 25; font.pixelSize: 11; color: Smooth.dim; text: gadget.modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : gadget.modelData.connected ? "Connected" : "Paired" }
                Label { visible: gadget.modelData.batteryAvailable; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: Math.round(gadget.modelData.battery * 100) + "%"; font.pixelSize: 12; color: Smooth.dim }
            }
        }
        Button { anchors.bottom: parent.bottom; width: parent.width; height: 36; icon: "list-add-symbolic"; name: "Add a device"; onClicked: root.settings("bluetooth") }
    }
    Item {
        visible: root.page === "sound"
        anchors { fill: parent; margins: 16 }
        Head { title: "Sound" }
        Flickable {
            anchors { fill: parent; topMargin: 48 }
            clip: true; contentHeight: soundPage.height; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: soundPage
                width: parent.width
                spacing: 4
                Small { text: "Play through" }
                Repeater { model: Smooth.outputs; Choice { required property var modelData; text: Smooth.outputName(modelData); on: modelData === Pipewire.defaultAudioSink; onChosen: Pipewire.preferredDefaultAudioSink = modelData } }
                Small { text: "Apps" }
                Mixer {}
                Button { width: parent.width; height: 36; name: "Sound settings"; onClicked: root.settings("pulseaudio") }
            }
        }
    }
    Item {
        visible: root.page === "power"
        anchors { fill: parent; margins: 16 }
        Head { title: "Power" }
        Column {
            id: powerPage
            y: 48; width: parent.width; spacing: 6
            Rectangle {
                visible: !!root.battery
                width: parent.width; height: 64; radius: 18; color: Smooth.card
                Ring { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; line: 4.5; value: root.battery?.percentage ?? 0; ink: value <= 0.15 && UPower.onBattery ? Smooth.bad : Smooth.good }
                Label { x: 70; y: 11; text: Math.round((root.battery?.percentage ?? 0) * 100) + "%"; font.pixelSize: 17; font.weight: Font.DemiBold }
                Label { x: 70; y: 35; font.pixelSize: 12; color: Smooth.dim; text: UPower.onBattery ? root.remaining ? root.remaining + " left" : "On battery" : root.battery?.state === UPowerDeviceState.Charging ? "Charging" + (root.remaining ? ", " + root.remaining + " to full" : "") : "Plugged in" }
            }
            Small { text: "Mode" }
            Repeater { model: root.modes; Choice { required property string modelData; required property int index; visible: index < 2 || PowerProfiles.hasPerformanceProfile; text: modelData; on: PowerProfiles.profile === index; onChosen: PowerProfiles.profile = index } }
            Button { width: parent.width; height: 36; name: "Power settings"; onClicked: root.settings("powerdevilprofilesconfig") }
        }
    }
    Item {
        visible: root.page === "tray"
        anchors { fill: parent; margins: 16 }
        Head { title: "Show on the bar" }
        ListView {
            anchors { fill: parent; topMargin: 48 }
            clip: true
            model: root.tray
            delegate: Item {
                id: entry
                required property var modelData
                width: ListView.view.width; height: 46
                Rectangle { anchors { fill: parent; topMargin: 2; bottomMargin: 2 } radius: 13; color: Smooth.card }
                IconImage { x: 14; anchors.verticalCenter: parent.verticalCenter; implicitSize: 18; source: entry.modelData.icon }
                Label { x: 44; width: parent.width - 110; anchors.verticalCenter: parent.verticalCenter; text: Smooth.trayName(entry.modelData) }
                Switch { name: "Show " + Smooth.trayName(entry.modelData); on: Smooth.onBar(entry.modelData); anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } onClicked: Smooth.pinTray(entry.modelData) }
            }
        }
    }
}

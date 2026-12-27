// The login twin of the lock screen (plasma/shells/touchgrass/contents/lockscreen/Touch.qml): keep the looks of both the same
import QtQuick
import QtQuick.Effects
import org.kde.breeze.components
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator

FocusScope {
    id: ui
    focus: true
    readonly property string time: Qt.formatTime(clock.dateTime, "HH:mm")
    readonly property bool night: config.nightStart < config.nightEnd ? time >= config.nightStart && time < config.nightEnd : time >= config.nightStart || time < config.nightEnd
    readonly property color moss: night ? "#1d3027" : "#24331a"
    readonly property color sprout: night ? "#a9cfa0" : "#c0d76c"
    readonly property color dew: night ? "#e6efdf" : "#f6f9ea"
    readonly property color dry: night ? "#a9bba6" : "#c3cfae"
    readonly property color butter: night ? "#f2e08a" : "#ffe14d"
    readonly property color bug: night ? "#f0a08c" : "#ff9c8a"
    readonly property color bare: night ? "#e6efdf" : "#ffffff"
    readonly property color halo: night ? "#0f2417" : "#18340a"
    FontLoader { id: letters; source: "font.ttf" }

    property bool open: false
    property bool busy: false
    property string note
    // shortcut: one account and one kind of session, add pickers here when the laptop gets a second
    readonly property string user: userModel.lastUser || (names.count ? names.objectAt(0).name : "")
    Instantiator { id: names; model: userModel; delegate: QtObject { required property string name } }

    function show() { open = true; idle.restart(); }
    function submit() { if (!busy) { busy = true; sddm.login(user, field.text, Math.max(0, sessionModel.lastIndex)); } }
    onOpenChanged: if (open) Window.window.requestActivate()

    Connections {
        target: sddm
        function onLoginFailed() { ui.busy = false; field.clear(); field.forceActiveFocus(); ui.show(); ui.note = "Wrong password"; noteReset.restart(); shake.restart(); }
    }
    KeyboardIndicator.KeyState { id: caps; key: Qt.Key_CapsLock }
    PlasmaClock.Clock { id: clock }
    Timer { id: noteReset; interval: 3000; onTriggered: ui.note = "" }
    Timer { id: idle; interval: 10000; onTriggered: if (!field.text && !ui.busy) ui.open = false }

    component Words: Text { color: ui.dew; textFormat: Text.PlainText; font { family: letters.font.family; styleName: letters.font.styleName; pixelSize: 15; weight: Font.DemiBold } }
    component OnGrass: Words { color: ui.bare; style: Text.Outline; styleColor: Qt.alpha(ui.halo, 0.85) }
    component Halo: MultiEffect { shadowEnabled: true; shadowBlur: 1; blurMax: 14; shadowVerticalOffset: 0; shadowHorizontalOffset: 0; shadowColor: ui.halo }
    component Glass: Rectangle { radius: height / 2; color: Qt.alpha(ui.moss, 0.86); border { width: 1; color: Qt.alpha(ui.sprout, ui.night ? 0.24 : 0.28) } }
    component Pill: Glass {
        id: pill
        property alias text: label.text
        signal clicked()
        width: label.width + 36; height: 36
        activeFocusOnTab: visible
        border.color: activeFocus ? ui.butter : Qt.alpha(ui.sprout, over.hovered ? 0.8 : 0.28)
        Accessible.role: Accessible.Button; Accessible.name: text; Accessible.onPressAction: clicked()
        Keys.onReturnPressed: clicked(); Keys.onEnterPressed: clicked(); Keys.onSpacePressed: clicked()
        Words { id: label; anchors.centerIn: parent; font.pixelSize: 14 }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: pill.clicked() }
    }

    Rectangle { anchors.fill: parent; color: ui.moss }
    Image { anchors.fill: parent; source: "grass.png"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "black"; opacity: ui.night ? 0.45 : 0 }
    Rectangle { anchors.fill: parent; color: ui.halo; opacity: ui.open ? 0.35 : 0; Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }

    MouseArea {
        property point last: Qt.point(-1, -1)
        anchors.fill: parent
        hoverEnabled: true
        onPressed: { ui.show(); field.forceActiveFocus(); }
        onPositionChanged: mouse => { if (last.x >= 0) ui.show(); last = Qt.point(mouse.x, mouse.y); }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.13
        spacing: -6
        layer.enabled: true
        layer.effect: Halo {}
        OnGrass { anchors.horizontalCenter: parent.horizontalCenter; text: ui.time; font { pixelSize: 168; letterSpacing: -5 } }
        OnGrass { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("en_GB").toString(clock.dateTime, "dddd  ·  d MMMM"); font.pixelSize: 30 }
    }

    Column {
        id: prompt
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.52
        spacing: 16
        opacity: ui.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: ui.open ? 200 : 150; easing.type: Easing.OutCubic } }

        Glass {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 340; height: 56
            border { width: 2; color: noteReset.running ? ui.bug : field.activeFocus ? ui.butter : Qt.alpha(ui.sprout, 0.28) }
            transform: Translate { id: nudge }
            SequentialAnimation { id: shake; loops: 2; NumberAnimation { target: nudge; property: "x"; to: 9; duration: 50 } NumberAnimation { target: nudge; property: "x"; to: -9; duration: 80 } NumberAnimation { target: nudge; property: "x"; to: 0; duration: 50 } }
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 24; rightMargin: 60 }
                focus: true
                clip: true
                verticalAlignment: TextInput.AlignVCenter
                color: ui.dew; selectionColor: ui.sprout; selectedTextColor: ui.moss
                font { family: letters.font.family; pixelSize: 18 }
                echoMode: TextInput.Password
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                readOnly: ui.busy
                cursorVisible: activeFocus && ui.open
                Accessible.name: "Password"
                onAccepted: if (ui.open) ui.submit()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) { clear(); ui.open = false; event.accepted = true; return; }
                    // Enter on the resting screen only opens it, as an empty password would count as a wrong one
                    event.accepted = !ui.open && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter); ui.show();
                }
            }
            Words { anchors { verticalCenter: parent.verticalCenter; left: field.left } visible: !field.text; color: ui.dry; text: "Password" }
            Rectangle {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 40; height: 40; radius: 20
                color: ui.butter
                activeFocusOnTab: ui.open
                border { width: activeFocus ? 3 : 0; color: ui.dew }
                Accessible.role: Accessible.Button; Accessible.name: "Log in"; Accessible.onPressAction: ui.submit()
                Keys.onReturnPressed: ui.submit(); Keys.onEnterPressed: ui.submit(); Keys.onSpacePressed: ui.submit()
                Words { anchors.centerIn: parent; text: "→"; color: ui.moss; font.pixelSize: 22 }
                TapHandler { enabled: ui.open; onTapped: ui.submit() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        OnGrass { anchors.horizontalCenter: parent.horizontalCenter; visible: text; text: [caps.locked ? "Caps Lock is on" : "", ui.note].filter(Boolean).join("  ·  "); Accessible.role: Accessible.AlertMessage; Accessible.name: text }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
        spacing: 12
        opacity: prompt.opacity
        enabled: ui.open
        Pill { visible: sddm.canSuspend; text: "Sleep"; onClicked: sddm.suspend() }
        Pill { visible: sddm.canReboot; text: "Restart"; onClicked: sddm.reboot() }
        Pill { visible: sddm.canPowerOff; text: "Shut down"; onClicked: sddm.powerOff() }
    }
    OnGrass {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 72 }
        opacity: 1 - prompt.opacity
        text: ui.night ? "Asleep in the grass" : "Time to touch grass"
        font.pixelSize: 24
        layer.enabled: true
        layer.effect: Halo {}
    }
    Battery { anchors { right: parent.right; bottom: parent.bottom; margins: 16 } opacity: prompt.opacity }
}

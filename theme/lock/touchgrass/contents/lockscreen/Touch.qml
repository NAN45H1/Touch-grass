import QtCore
import QtQuick
import QtQuick.Effects
import org.kde.breeze.components
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.private.sessions

FocusScope {
    id: ui
    focus: true
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    // The night colour scheme has its own colour for text on bare grass
    readonly property bool night: Qt.colorEqual(Kirigami.Theme.textColor, "#e6efdf")
    readonly property color moss: night ? "#1d3027" : "#24331a"
    readonly property color sprout: night ? "#a9cfa0" : "#c0d76c"
    readonly property color dew: night ? "#e6efdf" : "#f6f9ea"
    readonly property color dry: night ? "#a9bba6" : "#c3cfae"
    readonly property color butter: night ? "#f2e08a" : "#ffe14d"
    readonly property color bug: night ? "#f0a08c" : "#ff9c8a"
    readonly property color bare: night ? "#e6efdf" : "#ffffff"
    readonly property color halo: night ? "#0f2417" : "#18340a"
    // The widgets' font, in its bold cut as the desktop's clocks take it
    property string fontName
    readonly property string family: {
        const all = Qt.fontFamilies(), name = fontName, full = name.replace(/ (Extra|Semi|Ultra|Demi)?(Thin|Light)$/i, "");
        return [full + " SemiBold", full, name].find(f => all.includes(f)) ?? Qt.application.font.family;
    }
    Settings { id: look; location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/litewidgets/look.ini"; Component.onCompleted: ui.fontName = value("font", "") }

    property bool open: false          // The password field shows
    property bool ready: false         // Unlocked without a password, waits for a press
    property bool welcome: false
    readonly property bool finger: Boolean(authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint)
    property string fingerError
    readonly property string message: [caps.locked ? "Caps Lock is on" : "", root.notification].filter(Boolean).join("  ·  ")

    function show() { open = true; idle.restart(); }
    function hide() { open = false; root.clearPassword(); }
    function say(text) { if (text && !root.notification.includes(text)) root.notification += (root.notification ? "\n" : "") + text; }
    function submit() { if (ready) Qt.quit(); else if (!grace.running) authenticator.respond(field.text); }
    onOpenChanged: { if (open) Window.window.requestActivate(); authenticator.startAuthenticating(); }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind !== 0) return;    // The fingerprint reader reports below
            ui.show(); ui.say("Wrong password"); grace.restart(); shake.restart();
        }
        function onSucceeded() { if (authenticator.hadPrompt) { ui.welcome = true; leave.start(); } else { ui.ready = true; ui.show(); } }
        function onInfoMessageChanged() { ui.say(authenticator.infoMessage); }
        function onErrorMessageChanged() { ui.say(authenticator.errorMessage); }
        function onPromptChanged() { ui.say(authenticator.prompt); }
        function onNoninteractiveError(kind, from) { if (kind & ScreenLocker.Authenticator.Fingerprint) { ui.fingerError = from.errorMessage || "Not recognised, try again"; ui.show(); fingerReset.restart(); } }
    }
    Connections { target: root; function onClearPassword() { PasswordSync.password = ""; field.forceActiveFocus(); } }
    SessionManagement { id: session; onAboutToSuspend: root.clearPassword() }
    KeyboardIndicator.KeyState { id: caps; key: Qt.Key_CapsLock }
    PlasmaClock.Clock { id: clock }
    Timer { id: leave; interval: 250; onTriggered: Qt.quit() }
    Timer { id: grace; interval: 3000; onTriggered: { root.notification = ""; root.clearPassword(); authenticator.startAuthenticating(); } }
    Timer { id: fingerReset; interval: 3000; onTriggered: ui.fingerError = "" }
    Timer { id: idle; interval: 10000; onTriggered: if (!field.text && !ui.ready) ui.open = false }

    component Words: Text { color: ui.dew; textFormat: Text.PlainText; font { family: ui.family; pixelSize: 15; weight: Font.DemiBold } }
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
    Image { anchors.fill: parent; source: StandardPaths.writableLocation(StandardPaths.PicturesLocation) + "/Wallpapers/living-ascii/grass-still.png"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "black"; opacity: ui.night ? 0.45 : 0 }
    Rectangle { anchors.fill: parent; color: ui.halo; opacity: ui.open ? 0.35 : 0; Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }

    MouseArea {
        property point last: Qt.point(-1, -1)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: ui.open ? Qt.ArrowCursor : Qt.BlankCursor
        onPressed: { ui.show(); field.forceActiveFocus(); }
        onPositionChanged: mouse => { if (last.x >= 0) ui.show(); last = Qt.point(mouse.x, mouse.y); }
    }

    Column {
        id: face
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.13
        spacing: -6
        layer.enabled: true
        layer.effect: Halo {}
        OnGrass { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.dateTime, "HH:mm"); font { pixelSize: 168; letterSpacing: -5 } }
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
            id: box
            anchors.horizontalCenter: parent.horizontalCenter
            width: 340; height: 56
            border { width: 2; color: grace.running ? ui.bug : field.activeFocus ? ui.butter : Qt.alpha(ui.sprout, 0.28) }
            transform: Translate { id: nudge }
            SequentialAnimation { id: shake; loops: 2; NumberAnimation { target: nudge; property: "x"; to: 9; duration: 50 } NumberAnimation { target: nudge; property: "x"; to: -9; duration: 80 } NumberAnimation { target: nudge; property: "x"; to: 0; duration: 50 } }
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 24; rightMargin: 60 }
                focus: true
                clip: true
                verticalAlignment: TextInput.AlignVCenter
                color: ui.dew; selectionColor: ui.sprout; selectedTextColor: ui.moss
                font { family: ui.family; pixelSize: 18 }
                echoMode: TextInput.Password
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                readOnly: grace.running || authenticator.graceLocked || ui.ready || ui.welcome
                cursorVisible: activeFocus && ui.open
                Accessible.name: "Password"
                text: PasswordSync.password
                onTextEdited: { PasswordSync.password = text; text = Qt.binding(() => PasswordSync.password); }
                onAccepted: if (ui.open) ui.submit()
                Keys.onPressed: event => { if (event.key === Qt.Key_Escape) { ui.hide(); event.accepted = true; return; }
                    // Enter on the resting screen only opens it, as an empty password would count as a wrong one
                    event.accepted = !ui.open && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter); ui.show(); }
            }
            Words { anchors { verticalCenter: parent.verticalCenter; left: field.left } visible: !field.text; color: ui.dry; text: ui.welcome ? "Welcome back" : ui.ready ? "Unlocked, press Enter" : "Password" }
            Rectangle {
                id: go
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 40; height: 40; radius: 20
                color: ui.butter
                activeFocusOnTab: ui.open
                border { width: activeFocus ? 3 : 0; color: ui.dew }
                Accessible.role: Accessible.Button; Accessible.name: "Unlock"; Accessible.onPressAction: ui.submit()
                Keys.onReturnPressed: ui.submit(); Keys.onEnterPressed: ui.submit(); Keys.onSpacePressed: ui.submit()
                Kirigami.Icon { anchors.centerIn: parent; width: 22; height: 22; source: "go-next-symbolic"; isMask: true; color: ui.moss }
                TapHandler { enabled: ui.open; onTapped: ui.submit() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        Glass {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: ui.finger
            width: hint.width + 36; height: 36
            Words { id: hint; anchors.centerIn: parent; font.pixelSize: 14; text: ui.welcome ? "Unlocked" : ui.fingerError || "or touch the fingerprint reader" }
        }
        OnGrass { anchors.horizontalCenter: parent.horizontalCenter; visible: text; text: ui.message; horizontalAlignment: Text.AlignHCenter; Accessible.role: Accessible.AlertMessage; Accessible.name: text }
        Loader { anchors.horizontalCenter: parent.horizontalCenter; width: 340; visible: item?.visible ?? false; source: "file:///usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/MediaControls.qml" }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
        spacing: 12
        opacity: prompt.opacity
        enabled: ui.open
        Pill { visible: root.suspendToRamSupported; text: "Sleep"; onClicked: root.suspendToRam() }
        Pill { visible: session.canSwitchUser; text: "Switch user"; onClicked: session.switchUser() }
    }
    OnGrass {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 72 }
        opacity: 1 - prompt.opacity
        text: ui.night ? "Asleep in the grass" : "Gone to touch grass"
        font.pixelSize: 24
        layer.enabled: true
        layer.effect: Halo {}
    }
    Battery { anchors { right: parent.right; bottom: parent.bottom; margins: 16 } opacity: prompt.opacity }
}

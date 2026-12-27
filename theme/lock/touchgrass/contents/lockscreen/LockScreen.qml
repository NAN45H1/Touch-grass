// Touch grass lock screen. KDE's locker still does all the password handling; if Touch.qml has an error, KDE's own screen is loaded.
import QtQuick

Item {
    id: root
    // Names that KDE's locker and KDE's own screen expect
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()
    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false
    signal suspendToDisk()
    signal suspendToRam()
    implicitWidth: 800
    implicitHeight: 600

    Loader {
        anchors.fill: parent
        focus: true
        source: "Touch.qml"
        onStatusChanged: if (status === Loader.Error && source.toString().endsWith("Touch.qml")) Qt.callLater(() => setSource("file:///usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml"))
    }
}

// Touch grass login screen. If Touch.qml has an error, Kubuntu's own login screen is loaded.
import QtQuick

Item {
    width: 1600; height: 900
    Loader {
        anchors.fill: parent
        focus: true
        source: "Touch.qml"
        onStatusChanged: if (status === Loader.Error && source.toString().endsWith("Touch.qml")) Qt.callLater(() => setSource("file:///usr/share/sddm/themes/kubuntu/Main.qml"))
    }
}

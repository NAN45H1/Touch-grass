import QtQuick
import Quickshell.Widgets
import org.kde.kirigami as Kirigami

// A picture from a file, or an icon by name
Item {
    id: root
    property string source
    property real size: 32
    readonly property bool file: source.startsWith("/") || source.startsWith("file:") || source.startsWith("image:")
    width: size; height: size
    ClippingRectangle { anchors.fill: parent; visible: root.file; radius: root.size * 0.26; color: "transparent"
        Image { anchors.fill: parent; asynchronous: true; source: !root.file ? "" : root.source.startsWith("/") ? "file://" + root.source : root.source; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.size * 2, root.size * 2) } }
    Rectangle { anchors.fill: parent; visible: root.source.startsWith("color:"); radius: root.size * 0.26; color: visible ? root.source.slice(6) : "transparent"; border.width: 1; border.color: Smooth.veil(0.16) }
    Kirigami.Icon { anchors.fill: parent; visible: !root.file && !root.source.startsWith("color:"); source: root.file ? "" : root.source || fallback; fallback: "preferences-desktop-notification"; Kirigami.Theme.inherit: false; Kirigami.Theme.textColor: Smooth.ink }
}

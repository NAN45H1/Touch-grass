import QtQuick
Item {
    property var bar; property var pop; property var what
    implicitWidth: Math.min(label.implicitWidth, 420) + 24
    implicitHeight: 30
    Label { id: label; anchors.centerIn: parent; width: Math.min(implicitWidth, 420); text: parent.what ?? ""; font.pixelSize: 12 }
}

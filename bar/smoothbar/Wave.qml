import QtQuick
Row {
    width: 26; height: 20
    spacing: 2
    Repeater {
        model: 5
        Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3 + 17 * (Smooth.levels[index] ?? 0)
            radius: 1.5
            color: Smooth.songColour
        }
    }
}

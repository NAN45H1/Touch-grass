// SPDX-License-Identifier: MIT
import QtQuick
import QtQuick.Controls.Basic as C

// The window's contents. shell.qml gives it the data and runs what it asks for.
Rectangle {
    id: root
    property var all: []
    property var now: ({})
    property bool night: false
    property bool ready: false
    property string problem: ""
    property string family: Application.font.family
    signal run(var args)

    // The touch grass colours
    readonly property var set: night ? { glass: "#1d3027", well: "#18271f", ink: "#e6efdf", dim: "#a9bba6", leaf: "#86ad84", mark: "#f2e08a", bad: "#f0a08c" }
        : { glass: "#24331a", well: "#1f2b17", ink: "#f6f9ea", dim: "#c3cfae", leaf: "#a1bb57", mark: "#ffe14d", bad: "#ff9c8a" }
    color: set.glass
    function url(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""; }

    component Say: Text { color: root.set.ink; font { family: root.family; pixelSize: 14; weight: Font.Medium } elide: Text.ElideRight; textFormat: Text.PlainText }
    component Press: C.AbstractButton {
        id: press
        property int round: 12
        hoverEnabled: true
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        Accessible.name: text
        Keys.onReturnPressed: click()
        background: Rectangle { radius: press.round; color: "transparent"; border { width: press.visualFocus ? 2 : 0; color: root.set.ink } }
    }
    component Turn: Press {
        id: turn
        property string key
        text: key
        checked: root.now[key] === true
        enabled: root.now.on === true
        opacity: enabled ? 1 : 0.5
        width: label.implicitWidth + 74; height: 42
        Accessible.role: Accessible.CheckBox
        Accessible.checked: checked
        onClicked: root.run(["option", key, root.now[key] ? "off" : "on"])
        Rectangle {
            x: 6; anchors.verticalCenter: parent.verticalCenter
            width: 44; height: 25; radius: 13; color: turn.checked ? root.set.leaf : root.set.well
            Rectangle { x: turn.checked ? 22 : 3; y: 3; width: 19; height: 19; radius: 10; color: turn.checked ? root.set.glass : root.set.dim; Behavior on x { NumberAnimation { duration: 120 } } }
        }
        Say { id: label; x: 60; anchors.verticalCenter: parent.verticalCenter; text: turn.text }
    }

    Say { id: title; x: 28; y: 24; text: "Wallpapers"; font { pixelSize: 26; weight: Font.DemiBold } }
    Press {
        anchors { right: parent.right; rightMargin: 28; verticalCenter: title.verticalCenter }
        width: 84; height: 38; text: "Add"
        onClicked: root.run(["add"])
        Rectangle { anchors { fill: parent; margins: parent.visualFocus ? 3 : 0 } radius: 12; color: root.set.mark; opacity: parent.hovered ? 0.88 : 1 }
        Say { anchors.centerIn: parent; text: "Add"; color: root.set.glass; font.weight: Font.DemiBold }
    }

    GridView {
        id: grid
        anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: foot.top; leftMargin: 20; rightMargin: 20; topMargin: 18; bottomMargin: 8 }
        readonly property int columns: Math.max(1, Math.floor(width / 270))
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.round((cellWidth - 16) * 9 / 16) + 44
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        C.ScrollBar.vertical: C.ScrollBar {}
        model: root.all
        delegate: Press {
            id: tile
            required property var modelData
            readonly property bool on: root.now.on === true && root.now.path === modelData.path
            width: grid.cellWidth; height: grid.cellHeight
            text: modelData.name + (modelData.video ? ", video" : ", picture") + (on ? ", on your desktop" : "")
            onClicked: if (!on) root.run(["set", modelData.path])
            Rectangle {
                id: frame
                x: 8; y: 8; width: parent.width - 16; height: parent.height - 44; color: root.set.well; radius: 14
                Image { anchors.fill: parent; source: root.url(tile.modelData.still); sourceSize.width: 640; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                // A ring in the window's colour rounds the picture's corners
                Rectangle { anchors { fill: parent; margins: -6 } radius: 20; color: "transparent"; border { width: 6; color: root.set.glass } }
                Rectangle { anchors.fill: parent; radius: 14; color: "white"; opacity: tile.hovered && !tile.on ? 0.12 : 0 }
                Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border { width: tile.on ? 4 : 0; color: root.set.mark } }
                Rectangle {
                    visible: tile.modelData.video
                    anchors { right: parent.right; bottom: parent.bottom; margins: 10 }
                    width: kind.implicitWidth + 18; height: 24; radius: 12; color: Qt.alpha(root.set.glass, 0.86)
                    Say { id: kind; anchors.centerIn: parent; text: "Video"; font.pixelSize: 12 }
                }
            }
            Say { x: 10; y: frame.y + frame.height + 7; width: frame.width - 4; text: tile.modelData.name + (tile.on ? "  ·  on now" : ""); color: tile.on ? root.set.mark : root.set.ink }
        }
        Say { visible: root.ready && root.all.length === 0; anchors.centerIn: parent; text: "Nothing here yet. Add a video or picture."; color: root.set.dim }
    }

    Column {
        id: foot
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 24; rightMargin: 24; bottomMargin: 16 }
        spacing: 6
        Say { width: parent.width; visible: text !== ""; text: root.problem; color: root.set.bad; wrapMode: Text.Wrap }
        Flow {
            width: parent.width; spacing: 10
            Turn { key: "covered"; text: "Pause behind windows" }
            Turn { key: "battery"; text: "Pause on battery" }
            Turn { key: "sound"; text: "Sound" }
        }
    }
}

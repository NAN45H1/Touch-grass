import QtQuick

// The small picture of something kept: itself, its colour, its icon or a sign
Item {
    id: root
    property var item: null
    property real size: 34
    readonly property string face: item && (item.kind === "image" || item.kind === "files" && /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(item.files[0])) ? item.files[0] : ""
    readonly property string tint: Day.colour(item)
    width: size; height: size
    Picture { visible: root.face !== ""; size: root.size; source: root.face }
    Rectangle { visible: root.face === ""; anchors.fill: parent; radius: root.size * 0.26; color: root.tint || Smooth.veil(0.12); border.width: root.tint ? 1 : 0; border.color: Smooth.veil(0.16)
        Glyph { visible: !root.tint; anchors.centerIn: parent; size: root.size * 0.46; color: Smooth.dim; source: root.item?.kind === "files" ? "folder-documents-symbolic" : root.item?.kind === "code" ? "password-show-on-symbolic" : Day.link(root.item) ? "internet-web-browser-symbolic" : "text-field-symbolic" } }
}

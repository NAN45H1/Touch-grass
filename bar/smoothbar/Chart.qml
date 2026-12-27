import QtQuick
import QtQuick.Shapes

// A line through values from 0 to 1, oldest first
Shape {
    id: root
    property var values: []
    property color ink: Smooth.accent
    property bool filled: true
    property real line: 1.6
    preferredRendererType: Shape.CurveRenderer
    readonly property var points: values.map((v, i) => Qt.point(i * width / Math.max(1, values.length - 1), line / 2 + (height - line) * (1 - Math.max(0, Math.min(1, v)))))
    ShapePath { strokeColor: "transparent"; fillColor: root.filled ? Qt.alpha(root.ink, 0.16) : "transparent"; PathPolyline { path: root.points.length ? root.points.concat([Qt.point(root.width, root.height), Qt.point(0, root.height), root.points[0]]) : [] } }
    ShapePath { strokeColor: root.ink; strokeWidth: root.line; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap; PathPolyline { path: root.points } }
}

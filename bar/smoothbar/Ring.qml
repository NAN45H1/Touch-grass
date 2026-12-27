import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real value: 0
    property real line: 3
    property color ink: Smooth.accent
    width: 28; height: 28
    preferredRendererType: Shape.CurveRenderer
    component Arc: ShapePath {
        id: arc
        property real part: 1
        fillColor: "transparent"; strokeWidth: root.line; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.line) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * arc.part }
    }
    Arc { strokeColor: Smooth.veil(0.12) }
    Arc { strokeColor: root.ink; part: Math.max(0, Math.min(1, root.value)) }
}

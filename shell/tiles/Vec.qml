// A piece of vector art: a path with a vertical shade, or a stroke.
import QtQuick
import QtQuick.Shapes

Shape {
    id: v
    property string d
    property color a: "white"            // top
    property color b: a                  // bottom
    property real y0: 0
    property real y1: 52
    property color line: "transparent"
    property real w: 0
    property var dash: []
    property real dashAt: 0
    preferredRendererType: Shape.CurveRenderer
    transformOrigin: Item.TopLeft        // turns and scales around the path's own origin
    ShapePath {
        strokeWidth: v.w > 0 ? v.w : -1
        strokeColor: v.line
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        strokeStyle: v.dash.length ? ShapePath.DashLine : ShapePath.SolidLine
        dashPattern: v.dash.length ? v.dash : [1, 0]
        dashOffset: v.dashAt
        fillRule: ShapePath.OddEvenFill
        fillColor: v.w > 0 ? "transparent" : v.a
        fillGradient: v.w > 0 ? null : shade
        PathSvg { path: v.d }
    }
    LinearGradient { id: shade; x1: 0; x2: 0; y1: v.y0; y2: v.y1; GradientStop { position: 0; color: v.a } GradientStop { position: 1; color: v.b } }
}

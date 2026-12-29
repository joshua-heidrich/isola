// One stroke of the pen between two points: swells, and runs out into points.
// The long ones are drawn as light that runs out instead: a sliver a few
// hundred times longer than wide is lost in the curve renderer.
import QtQuick
import QtQuick.Shapes
Item {
    id: s
    property real x0; property real y0; property real x1; property real y1
    property real w: 1.6
    property color color
    readonly property real len: Math.max(1, Math.hypot(x1 - x0, y1 - y0))
    readonly property real nx: -(y1 - y0) / len * w
    readonly property real ny: (x1 - x0) / len * w
    readonly property bool far: len > 90
    component Line: Rectangle {
        id: l
        required property real part
        required property real thick
        readonly property bool lying: Math.abs(s.x1 - s.x0) > Math.abs(s.y1 - s.y0)
        readonly property color none: Qt.rgba(s.color.r, s.color.g, s.color.b, 0)
        width: lying ? s.len * part : thick; height: lying ? thick : s.len * part
        x: (s.x0 + s.x1) / 2 - width / 2; y: (s.y0 + s.y1) / 2 - height / 2
        antialiasing: true
        gradient: Gradient { orientation: l.lying ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: l.none }
            GradientStop { position: 0.3; color: s.color }
            GradientStop { position: 0.7; color: s.color }
            GradientStop { position: 1; color: l.none } }
    }
    Loader { active: s.far; sourceComponent: Item { Line { part: 1; thick: 0.8 } Line { part: 0.7; thick: 0.6 + 0.5 * s.w } } }
    Loader {
        active: !s.far
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1; fillColor: s.color
                startX: s.x0; startY: s.y0
                PathCubic { x: s.x1; y: s.y1; control1X: s.x0 + (s.x1 - s.x0) * 0.3 + s.nx; control1Y: s.y0 + (s.y1 - s.y0) * 0.3 + s.ny; control2X: s.x0 + (s.x1 - s.x0) * 0.7 + s.nx; control2Y: s.y0 + (s.y1 - s.y0) * 0.7 + s.ny }
                PathCubic { x: s.x0; y: s.y0; control1X: s.x0 + (s.x1 - s.x0) * 0.7 - s.nx; control1Y: s.y0 + (s.y1 - s.y0) * 0.7 - s.ny; control2X: s.x0 + (s.x1 - s.x0) * 0.3 - s.nx; control2Y: s.y0 + (s.y1 - s.y0) * 0.3 - s.ny }
            }
        }
    }
}

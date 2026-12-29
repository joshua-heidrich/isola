// =============================================================================
// Glass look: a circle, exact at any size (a Rectangle with a large radius is
// drawn as a polygon, and glass shows every one of its corners). A ring of `rim`,
// or a disc with rim 0.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: hoop
    property color tone: Theme.text
    property real rim: 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: hoop.rim > 0 ? hoop.tone : "transparent"
        strokeWidth: hoop.rim > 0 ? hoop.rim : -1
        fillColor: hoop.rim > 0 ? "transparent" : hoop.tone
        PathAngleArc { centerX: hoop.width / 2; centerY: hoop.height / 2; radiusX: (hoop.width - hoop.rim) / 2; radiusY: (hoop.height - hoop.rim) / 2; startAngle: 0; sweepAngle: 360 }
    }
}

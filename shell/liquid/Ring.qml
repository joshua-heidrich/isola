// =============================================================================
// Glass look: a value as a ring. As far as it has come the ring is thick, the
// rest of the way is a thread; the two never touch, glass does not lie on glass.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: ring

    property real value: 0              // 0..1
    property real thick: 46
    property real thread: 7
    property color tone: Theme.text
    readonly property real r: width / 2 - thick / 2
    readonly property real sweep: Math.max(0.01, 360 * Math.min(1, value))
    // the round ends reach beyond the arc
    readonly property real room: (thick / 2 + 16) / Math.max(1, r) * 180 / Math.PI

    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: ring.tone; strokeWidth: ring.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: ring.sweep }
    }
    ShapePath {
        strokeColor: ring.sweep + 2 * ring.room < 358 ? Theme.trace(ring.tone, 0.3) : "transparent"
        strokeWidth: ring.thread; fillColor: "transparent"; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90 + ring.sweep + ring.room; sweepAngle: Math.max(0.01, 360 - ring.sweep - 2 * ring.room) }
    }
}

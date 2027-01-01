// Milk: the filled part of a slider, clear glass with a round end that stays as it is however it is moved. (Not a
// Rectangle: nearly empty it still has to fit into the round end of its track.)
// The wallpaper in it stays where it is, the glass only runs over it.
import QtQuick
import QtQuick.Shapes
import "../../theme"
import ".."

Shape {
    id: tide

    property real front: 0
    property color color: Theme.fill

    readonly property real r: height / 2
    // When the two round ends overlap, join their arcs where the circles
    // intersect. Both keep the track's radius all the way down to zero.
    readonly property real cap: Math.max(0, Math.min(r, front / 2))
    readonly property real inset: r - Math.sqrt(cap * (2 * r - cap))

    visible: front > 0.5
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillColor: tide.color
        startX: tide.cap; startY: tide.inset
        PathLine { x: tide.front - tide.cap; y: tide.inset }
        PathArc { x: tide.front - tide.cap; y: tide.height - tide.inset; radiusX: tide.r; radiusY: tide.r }
        PathLine { x: tide.cap; y: tide.height - tide.inset }
        PathArc { x: tide.cap; y: tide.inset; radiusX: tide.r; radiusY: tide.r }
    }
}

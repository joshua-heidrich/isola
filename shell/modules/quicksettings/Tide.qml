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
    readonly property real heel: Math.min(r, front / 2)
    readonly property real nose: Math.max(0.01, Math.min(front - heel, r))

    visible: front > 0.5
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillColor: tide.color
        startX: tide.heel; startY: 0
        PathLine { x: tide.front - tide.nose; y: 0 }
        PathArc { x: tide.front - tide.nose; y: tide.height; radiusX: tide.nose; radiusY: tide.r }
        PathLine { x: tide.heel; y: tide.height }
        PathArc { x: tide.heel; y: 0; radiusX: Math.max(0.01, tide.heel); radiusY: tide.r }
    }
}

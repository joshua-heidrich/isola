// Milk: the filled part of a slider, clear glass with a weight. While it moves its front runs ahead of its
// shoulders and is drawn out to a nose; stopped or turned round it is pushed flat and swings back to round.
// The wallpaper in it stays where it is, the glass only runs over it.
import QtQuick
import QtQuick.Shapes
import "../../theme"
import ".."

Shape {
    id: tide

    property real front: 0
    property color color: Theme.fill

    property real behind: front
    Behavior on behind { Spring { kind: "opening" } }
    readonly property real r: height / 2
    readonly property real heel: Math.min(r, front / 2)
    readonly property real nose: Math.max(0.01, Math.min(front - heel, Math.max(0.25 * r, Math.min(1.7 * r, r + 0.7 * (front - behind)))))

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

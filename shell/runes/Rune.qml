// One sign out of Runes.js, drawn around its own middle. It is densest at the
// top and thins out towards the foot. `run` (0..1) sends a light along all of
// its strokes at once.
import QtQuick
import QtQuick.Shapes
import "../theme"
import "Runes.js" as Runes
import "../tiles/Tones.js" as Tones
Shape {
    id: r
    property string name
    property color color: "white"
    property color light: "white"
    property real size: 1                // 1: a field of 60 pixels
    property real fade: Theme.lightBase ? 0.7 : 0.5             // what is left at the foot
    property real strength: 1
    property real run: 0
    readonly property var sign: Runes.signs[name] ?? null
    preferredRendererType: Shape.CurveRenderer
    transformOrigin: Item.TopLeft
    ShapePath {
        scale: Qt.size(r.size, r.size)
        strokeWidth: -1
        fillGradient: LinearGradient { x1: 0; y1: -28 * r.size; x2: 0; y2: 30 * r.size
            GradientStop { position: 0; color: Tones.alpha(r.color, r.strength) }
            GradientStop { position: 1; color: Tones.alpha(r.color, r.strength * r.fade) } }
        PathSvg { path: r.sign?.d ?? "" }
    }
    ShapePath {
        scale: Qt.size(r.size, r.size)
        fillColor: "transparent"
        strokeColor: Tones.alpha(r.light, r.run > 0 && r.run < 1 ? Math.sin(Math.PI * r.run) : 0)
        strokeWidth: 2
        capStyle: ShapePath.RoundCap
        strokeStyle: ShapePath.DashLine
        dashPattern: [7, 200]
        dashOffset: 8 - 50 * r.run
        PathSvg { path: r.run > 0 && r.run < 1 ? r.sign?.l ?? "" : "" }
    }
}

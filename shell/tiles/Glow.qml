// Soft light around a point.
import QtQuick
import QtQuick.Shapes
Shape {
    id: g
    property real r: 20
    property color color: "white"
    property real core: 0.5              // opacity in the middle
    preferredRendererType: Shape.CurveRenderer
    transformOrigin: Item.TopLeft
    function at(k) { return Qt.rgba(color.r, color.g, color.b, core * k); }
    ShapePath {
        strokeWidth: -1
        fillGradient: RadialGradient { centerX: 0; centerY: 0; focalX: 0; focalY: 0; centerRadius: g.r
            GradientStop { position: 0; color: g.at(1) } GradientStop { position: 0.25; color: g.at(0.62) } GradientStop { position: 0.5; color: g.at(0.27) }
            GradientStop { position: 0.75; color: g.at(0.07) } GradientStop { position: 1; color: g.at(0) } }
        PathSvg { path: "M" + -g.r + " " + -g.r + "H" + g.r + "V" + g.r + "H" + -g.r + "Z" }
    }
}

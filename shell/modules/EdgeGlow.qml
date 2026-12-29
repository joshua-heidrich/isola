// The right edge of a level fill glowing while it is dragged. The light is a
// ring around a point further left than the rounded end itself: it touches
// the end at its rightmost point and thins out along the curve, so only the
// edge lights up, and nothing falls outside
// the fill. Child of the fill, drawn in the outline of `width` x `height`.
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: glow

    property bool on: false
    property real edge: 0               // x of the fill's right end
    property color tint: Theme.accent
    property real strength: 1
    property real inner: 18             // how far it reaches into the fill

    readonly property real ring: height                 // twice the end's radius
    readonly property real cx: edge - ring
    function shade(a) { return Qt.rgba(tint.r, tint.g, tint.b, a * strength); }

    opacity: on ? 1 : 0
    visible: opacity > 0 && !Theme.clearType
    Behavior on opacity { NumberAnimation { duration: glow.on ? Theme.animBase : 2 * Theme.animSheet; easing.type: Easing.OutCubic } }
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillGradient: RadialGradient {
            centerX: glow.cx; centerY: glow.height / 2; centerRadius: glow.ring
            focalX: glow.cx; focalY: glow.height / 2
            GradientStop { position: (glow.ring - glow.inner) / glow.ring; color: glow.shade(0) }
            GradientStop { position: (glow.ring - glow.inner / 2) / glow.ring; color: glow.shade(0.28) }
            GradientStop { position: 1; color: glow.shade(1) }
        }
        // Only the right side of the ring
        PathRectangle {
            x: Math.max(0, glow.cx)
            width: Math.max(0, glow.width - x)
            height: glow.height
            topRightRadius: height / 2
            bottomRightRadius: height / 2
            topLeftRadius: x > 0 ? 0 : Math.min(width, height) / 2
            bottomLeftRadius: topLeftRadius
        }
    }
}

// A world: a lit ball with its bands, its air, and the night on one side.
import QtQuick
import QtQuick.Shapes
import "../tiles"
import "Mat.js" as M
Item {
    id: ball
    property real r: 18
    property int kind: 3
    property real turn: 0                // moves the weather
    property bool air: true
    property real night: 1
    readonly property var w: M.worlds[kind % M.worlds.length]
    width: 0; height: 0
    Glow { visible: ball.air; r: ball.r * 1.42; color: ball.w.air; core: 0.62 }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1
            fillGradient: RadialGradient { centerX: -ball.r * 0.35; centerY: -ball.r * 0.4; focalX: centerX; focalY: centerY; centerRadius: ball.r * 1.55
                GradientStop { position: 0; color: ball.w.a } GradientStop { position: 0.42; color: ball.w.b } GradientStop { position: 1; color: ball.w.c } }
            PathAngleArc { radiusX: ball.r; radiusY: ball.r; startAngle: 0; sweepAngle: 360 } } }
    Item { rotation: -16
        Repeater { model: [[-0.72, -0.56, 0.35], [-0.34, -0.12, 0.5], [0.10, 0.20, 0.32], [0.36, 0.62, 0.45], [0.76, 0.84, 0.3]]
            Vec { required property var modelData; required property int index
                d: M.band(ball.r * 0.995, modelData[0] * ball.r, modelData[1] * ball.r, ball.r * 0.10, ball.r * 0.045, ball.turn + index * 2); a: M.alpha(ball.w.d, modelData[2] * 1.2); b: M.alpha(ball.w.d, modelData[2] * 0.7); y0: -ball.r; y1: ball.r } } }
    // Night, and the light in the air on the day side
    Shape { rotation: 45; opacity: ball.night; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1
            fillGradient: LinearGradient { x1: -ball.r * 0.2; x2: ball.r; y1: 0; y2: 0; GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.55; color: "#8c02040a" } GradientStop { position: 1; color: "#e002040a" } }
            PathAngleArc { radiusX: ball.r + 0.2; radiusY: ball.r + 0.2; startAngle: 0; sweepAngle: 360 } } }
    Vec { rotation: -135; d: "M" + (0.5 * ball.r) + " " + (-0.866 * ball.r) + "A" + ball.r + " " + ball.r + " 0 0 1 " + (0.5 * ball.r) + " " + (0.866 * ball.r); line: M.alpha("#ffffff", 0.5); w: Math.max(0.7, ball.r * 0.05) }
}

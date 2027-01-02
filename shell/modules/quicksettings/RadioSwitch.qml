// A solid track with a round window in it that runs from one end to the other. One path, so that the
// material finds a single density all over it.
import QtQuick
import QtQuick.Shapes
import "../../theme"

Shape {
    id: sw

    property bool on: false
    property color color: Theme.text
    // (a Shape takes its implicit size from the path, which must not depend on it)
    readonly property real long: 50
    readonly property real r: 14
    readonly property real hole: r - 4.5
    property real way: on ? 1 : 0
    Behavior on way { enabled: sw.visible; Spring { kind: "snappy" } }
    readonly property real at: r + (long - 2 * r) * way

    width: long
    height: 2 * r
    opacity: color.a
    antialiasing: true
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillColor: Qt.rgba(sw.color.r, sw.color.g, sw.color.b, 1)
        PathSvg {
            path: `M${sw.r} 0H${sw.long - sw.r}A${sw.r} ${sw.r} 0 0 1 ${sw.long - sw.r} ${2 * sw.r}H${sw.r}A${sw.r} ${sw.r} 0 0 1 ${sw.r} 0Z`
                + `M${sw.at - sw.hole} ${sw.r}a${sw.hole} ${sw.hole} 0 1 0 ${2 * sw.hole} 0a${sw.hole} ${sw.hole} 0 1 0 ${-2 * sw.hole} 0Z`
        }
    }
}

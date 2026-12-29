// The light on a surface (theme/Plate.qml): a hairline on the upper rim where
// it stands out, on the lower one where it is carved in, and a shade under it.
import QtQuick
import QtQuick.Shapes
import "../theme"
Item {
    id: trim
    property Item plate
    readonly property real r: Math.min(plate?.radius ?? 0, width / 2, height / 2)
    readonly property bool sunk: plate?.kind === "sunk"
    readonly property real a: Math.min(1, 3 * (plate?.color.a ?? 0))
    visible: a > 0 && height > 12
    component Edge: Shape {
        id: e
        property bool upper: true
        property color ink
        property real r
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // Along one side and into both corners, where it fades
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient { x1: 0; x2: 0; y1: e.upper ? 0 : e.height; y2: e.upper ? e.r + 2 : e.height - e.r - 2
                GradientStop { position: 0; color: e.ink } GradientStop { position: 1; color: Qt.rgba(e.ink.r, e.ink.g, e.ink.b, 0) } }
            fillRule: ShapePath.OddEvenFill
            PathRectangle { width: e.width; height: e.height; radius: e.r }
            PathRectangle { x: 1; y: 1; width: Math.max(0, e.width - 2); height: Math.max(0, e.height - 2); radius: Math.max(0, e.r - 1) }
        }
    }
    Edge { r: trim.r; upper: !trim.sunk; ink: Qt.rgba(1, 1, 1, (Theme.lightBase ? 0.85 : trim.sunk ? 0.10 : 0.16 + 0.22 * (trim.plate?.strong ?? 0)) * trim.a) }
    Edge { r: trim.r; upper: trim.sunk; ink: Qt.rgba(0, 0, 0, (Theme.lightBase ? 0.10 : 0.34) * trim.a) }
}

// Sukashi: the two windows in the disc show the wallpaper through the glass.
// Use the wider bridge from assets/logo-mono-small.svg at bar size.
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: mark

    property real size: 24
    property color color: Theme.accent
    property bool raised: false

    implicitWidth: size
    implicitHeight: size
    preferredRendererType: Shape.CurveRenderer
    scale: raised ? 1.09 : 1
    Behavior on scale { Spring { kind: "press" } }

    ShapePath {
        strokeWidth: -1
        fillColor: mark.color
        fillRule: ShapePath.OddEvenFill
        scale: Qt.size(mark.size / 512, mark.size / 512)
        PathSvg {
            path: mark.size <= 32
                ? "M40.0 256.0a216 216 0 1 0 432 0a216 216 0 1 0 -432 0zM207.8 235.0A13 13 0 0 1 194.9 220.4A116.06 116.06 0 0 1 425.1 220.4A13 13 0 0 1 412.2 235.0zM99.8 277.0A13 13 0 0 0 86.9 291.6A116.06 116.06 0 0 0 317.1 291.6A13 13 0 0 0 304.2 277.0z"
                : "M40.0 256.0a216 216 0 1 0 432 0a216 216 0 1 0 -432 0zM198.4 239.0A13 13 0 0 1 185.5 224.5A125.39 125.39 0 0 1 434.5 224.5A13 13 0 0 1 421.6 239.0zM90.4 273.0A13 13 0 0 0 77.5 287.5A125.39 125.39 0 0 0 326.5 287.5A13 13 0 0 0 313.6 273.0z"
        }
    }
}

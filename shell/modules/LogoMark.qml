// Sukashi: the two windows in the disc show the wallpaper through the glass.
// Use the wider bridge from assets/logo-mono-small.svg at bar size.
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: mark

    property real size: 24
    property color color: Theme.accent
    property bool hovered: false
    property bool raised: hovered

    implicitWidth: size
    implicitHeight: size
    preferredRendererType: Shape.CurveRenderer
    scale: raised ? 1.09 : 1
    Behavior on scale { Spring { kind: "press" } }

    // Let the turn lead, then bring the two cutouts onto the same axis.
    property real turn: hovered ? 1 : 0
    Behavior on turn { Spring { kind: "sheet" } }
    readonly property real offset: 54 * (1 - turn * turn)

    // The shape's implicit bounds can be smaller than its SVG viewport.
    transform: Rotation {
        origin.x: mark.size / 2
        origin.y: mark.size / 2
        angle: 90 * mark.turn
    }

    ShapePath {
        strokeWidth: -1
        fillColor: mark.color
        fillRule: ShapePath.OddEvenFill
        scale: Qt.size(mark.size / 512, mark.size / 512)
        PathSvg {
            path: "M40 256a216 216 0 1 0 432 0a216 216 0 1 0 -432 0z"
                + (mark.size <= 32
                    ? `M${153.8 + mark.offset} 235a13 13 0 0 1 -12.9 -14.6a116.06 116.06 0 0 1 230.2 0a13 13 0 0 1 -12.9 14.6z`
                    + `M${153.8 - mark.offset} 277a13 13 0 0 0 -12.9 14.6a116.06 116.06 0 0 0 230.2 0a13 13 0 0 0 -12.9 -14.6z`
                    : `M${144.4 + mark.offset} 239a13 13 0 0 1 -12.9 -14.5a125.39 125.39 0 0 1 249 0a13 13 0 0 1 -12.9 14.5z`
                    + `M${144.4 - mark.offset} 273a13 13 0 0 0 -12.9 14.5a125.39 125.39 0 0 0 249 0a13 13 0 0 0 -12.9 -14.5z`)
        }
    }
}

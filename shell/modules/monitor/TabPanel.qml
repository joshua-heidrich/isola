// The Activity sheet's detail panel and the selected vital's tab as ONE
// filled shape: the panel reaches out to the left and takes the selected
// tile in, joined by concave fillets. One path, one fill - two translucent
// rectangles side by side would show a hairline where they meet under
// fractional scaling. Move `tabY`/`tabH` and the tab glides along the rail.
//
//   ╭──────────────╮      x = 0 .. joinX        the rail (tab lives here)
//   ╰─╮            │      x = joinX .. width    the panel
//     ╰──╮ panel   │
//   tab   ╞        │
//     ╭──╯         │
//   ╭─╯            │
import QtQuick
import QtQuick.Shapes
import "../../theme"

Shape {
    id: shape

    property real joinX: 400          // the panel's left edge
    property real tabY: 200
    property real tabH: 200
    property real panelR: 30
    property real tabR: 26
    // The tile above or below nests in this curve: give it the tile's radius
    // plus the gap, and the gap stays the same all the way around the corner
    property real filletR: 38
    property color fill: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)

    preferredRendererType: Shape.CurveRenderer

    // Inside ShapePath the parent chain is undefined: bind through `shape`
    ShapePath {
        fillColor: shape.fill
        strokeWidth: -1
        strokeColor: "transparent"

        startX: shape.joinX + shape.panelR
        startY: 0
        // The panel, clockwise from its top-left
        PathLine { x: shape.width - shape.panelR; y: 0 }
        PathArc { x: shape.width; y: shape.panelR; radiusX: shape.panelR; radiusY: shape.panelR }
        PathLine { x: shape.width; y: shape.height - shape.panelR }
        PathArc { x: shape.width - shape.panelR; y: shape.height; radiusX: shape.panelR; radiusY: shape.panelR }
        PathLine { x: shape.joinX + shape.panelR; y: shape.height }
        PathArc { x: shape.joinX; y: shape.height - shape.panelR; radiusX: shape.panelR; radiusY: shape.panelR }
        // Up the panel's left edge to the tab, curving out into it
        PathLine { x: shape.joinX; y: shape.tabY + shape.tabH + shape.filletR }
        PathArc {
            x: shape.joinX - shape.filletR; y: shape.tabY + shape.tabH
            radiusX: shape.filletR; radiusY: shape.filletR
            direction: PathArc.Counterclockwise
        }
        // The tab, around its rounded left end
        PathLine { x: shape.tabR; y: shape.tabY + shape.tabH }
        PathArc { x: 0; y: shape.tabY + shape.tabH - shape.tabR; radiusX: shape.tabR; radiusY: shape.tabR }
        PathLine { x: 0; y: shape.tabY + shape.tabR }
        PathArc { x: shape.tabR; y: shape.tabY; radiusX: shape.tabR; radiusY: shape.tabR }
        // Back into the panel and on up its left edge
        PathLine { x: shape.joinX - shape.filletR; y: shape.tabY }
        PathArc {
            x: shape.joinX; y: shape.tabY - shape.filletR
            radiusX: shape.filletR; radiusY: shape.filletR
            direction: PathArc.Counterclockwise
        }
        PathLine { x: shape.joinX; y: shape.panelR }
        PathArc { x: shape.joinX + shape.panelR; y: 0; radiusX: shape.panelR; radiusY: shape.panelR }
    }
}

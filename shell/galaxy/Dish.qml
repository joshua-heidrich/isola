// Messages: the dish listens into space. A new one comes in as waves.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int count: 0
    property bool quiet: false
    property bool fresh: false
    width: 62; skyTop: "#0b1422"; skyBottom: "#1b2c42"
    property real wave: 0
    function ring() { incoming.restart(); }
    onHoveredChanged: if (hovered && !quiet) ring()
    NumberAnimation { id: incoming; target: tile; property: "wave"; from: 0; to: 3; duration: 1700 }
    Layer { depth: -0.8; Stars { anchors.fill: parent; count: 10 } }
    Layer { depth: 0.1
        Repeater { model: 3; Vec { required property int index; readonly property real r: 9 + index * 7; readonly property real p: tile.wave - (2 - index) * 0.4
            x: 38; y: 17; rotation: -45; d: "M" + r * 0.5 + " " + -r * 0.866 + "A" + r + " " + r + " 0 0 1 " + r * 0.5 + " " + r * 0.866; line: M.beam.lit; w: 2; opacity: tile.quiet ? 0 : Math.max(tile.fresh ? 0.75 - 0.2 * index : 0.16, p > 0 && p < 1 ? Math.sin(Math.PI * p) : 0) } } }
    Layer { depth: 0.6
        Vec { d: "M20 34L15 48H33L28 34Z"; a: M.hull.lit; b: M.hull.lo; y0: 34; y1: 48 }
        Rectangle { x: 10; y: 46.5; width: 28; height: 5; radius: 1.5; color: M.hull.mid }
        Item { x: 25; y: 28; rotation: -45 + (tile.quiet ? 75 : 8 * tile.live)
            Vec { d: "M-2 -19Q15 0 -2 19Q-14 13 -14 0Q-14 -13 -2 -19Z"; a: M.hull.hi; b: M.hull.lo; y0: -19; y1: 19 }
            Vec { d: "M-2 -19Q5 0 -2 19Q-9 0 -2 -19Z"; a: "#1d2b3a"; b: "#5f7f9c"; y0: -19; y1: 19 }
            Vec { d: "M-1 -13L15 0L-1 13M-4 0H14"; line: M.hull.lit; w: 1.2 }
            Rectangle { x: 13; y: -2.4; width: 4.8; height: 4.8; radius: 2.4; color: tile.quiet ? M.hull.mid : tile.fresh ? "#ffb84d" : M.beam.lit } } }
    Layer { depth: 1; Fig { visible: tile.count > 0 && !tile.bare; x: 45; y: 37; text: tile.count; size: 18 } }
}

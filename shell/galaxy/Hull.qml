// The frame of a tile: a plate of steel with cut corners.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: hull
    property Item tile
    function plate(m, c) { const w = width - m, h = height - m; return "M" + (m + c) + " " + m + "H" + (w - c) + "L" + w + " " + (m + c) + "V" + (h - c) + "L" + (w - c) + " " + h + "H" + (m + c) + "L" + m + " " + (h - c) + "V" + (m + c) + "Z"; }
    Vec { d: hull.plate(0, 6); a: "#04070b" }
    Vec { d: hull.plate(0.7, 5.6); a: M.hull.hi; b: M.hull.lo; y0: 0; y1: hull.height }
    Vec { d: hull.plate(0.7, 5.6); a: M.beam.lit; b: M.beam.mid; y0: 0; y1: hull.height; opacity: 0.8 * (hull.tile?.live ?? 0) }
    Vec { d: hull.plate(2, 5); a: "#060a0f" }
}

// The way out: a ship lifts off from the home world.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    width: 64; skyTop: "#0a1220"; skyBottom: "#1a2c44"
    Layer { depth: -0.8; Stars { anchors.fill: parent; count: 16 } }
    Layer { depth: -0.1; Ball { x: 20; y: 62; r: 34; kind: 3 } }
    Layer { depth: 0.8
        Item { x: 38 + 5 * tile.live; y: 24 - 5 * tile.live; rotation: 42
            Glow { y: 16; r: 13 + 4 * tile.live; color: "#7fd0ff"; core: 0.75 }
            Vec { d: "M-3 11Q-3.4 " + (19 + 7 * tile.live) + " 0 " + (25 + 9 * tile.live) + "Q3.4 " + (19 + 7 * tile.live) + " 3 11Z"; a: "#ffffff"; b: "#003f95d8"; y0: 11; y1: 28 + 6 * tile.live }
            Vec { d: "M-3.4 3L-11 12V15L-3.4 11.5ZM3.4 3L11 12V15L3.4 11.5Z"; a: M.hull.lit; b: M.hull.lo; y0: 3; y1: 15 }
            Vec { d: "M0 -17C4.6 -11 5 -4 4 12H-4C-5 -4 -4.6 -11 0 -17Z"; a: "#f4faff"; b: M.hull.mid; y0: -17; y1: 12 }
            Vec { d: "M0 -17C4.6 -11 5 -4 4 12H0Z"; a: "#30000000" }
            Vec { d: "M0 -9.5C2 -7.5 2 -4.5 0 -2.5C-2 -4.5 -2 -7.5 0 -9.5Z"; a: M.beam.lit; b: M.beam.lo; y0: -9; y1: -2 } } }
}

// The big top: it opens its flaps, somebody is already looking.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    width: 66; paint: "#4a2fa8"; by: 36; rays: 0.12
    readonly property real hop: Math.abs(Math.sin(time * 7)) * 2.4 * live
    readonly property var feet: [6, 15.3, 24.6, 41.4, 50.7, 60]
    Layer { depth: -0.5
        Repeater { model: 8; Vec { required property int index; x: 4 + (index * 31) % 60; y: 7 + (index * 17) % 20; d: M.star(1.9, 0.4, 4); a: "#ffe9a0"; opacity: 0.35 + 0.6 * tile.live * (0.5 + 0.5 * Math.sin(tile.time * 9 + index * 2)) } } }
    Layer { depth: 0.5
        Item { y: -tile.hop
            transform: Scale { origin.x: 33; origin.y: 48; yScale: 1 + 0.05 * Math.sin(tile.time * 14) * tile.live; xScale: 1 - 0.03 * Math.sin(tile.time * 14) * tile.live }
            // Inside: light, and eyes
            Vec { d: "M22 28H44V48H22Z"; a: "#ffd766"; b: "#ff8a2b"; y0: 28; y1: 48 }
            Rectangle { x: 24.6; y: 29; width: 16.8; height: 20; color: "#2a0a1e"; opacity: 1 - 0.85 * tile.live }
            Eyes { x: 33; y: 39 - 2 * tile.live; gap: 7; r: 2.7; at: Qt.point(tile.px, tile.py); wide: Math.sin(tile.time * 2.3) > 0.94 ? 0 : 0.7 + 0.5 * tile.live }
            // Walls
            Repeater { model: 5; Vec { required property int index; visible: index !== 2; readonly property real p: tile.feet[index]; readonly property real q: tile.feet[index + 1]; readonly property real k: (index < 2 ? 1 : -1) * 0
                d: "M" + p + " 27H" + q + "L" + (33 + (q - 33) * 1.05) + " 48H" + (33 + (p - 33) * 1.05) + "Z"; a: index % 2 ? M.cream : M.velvet.hi; b: index % 2 ? "#d6b98c" : M.velvet.mid; y0: 27; y1: 48 } }
            // Flaps
            Vec { readonly property real o: 1.2 + 7.6 * tile.live; d: "M22.6 27H33C32 35 " + (30 - o) + " 38 " + (24.6 - o * 0.4) + " 48H22Z"; a: M.velvet.lit; b: M.velvet.lo; y0: 27; y1: 48 }
            Vec { readonly property real o: 1.2 + 7.6 * tile.live; d: "M43.4 27H33C34 35 " + (36 + o) + " 38 " + (41.4 + o * 0.4) + " 48H44Z"; a: M.velvet.lit; b: M.velvet.lo; y0: 27; y1: 48 }
            // Roof
            Repeater { model: 5; Vec { required property int index; readonly property real p: tile.feet[index]; readonly property real q: tile.feet[index + 1]
                d: "M33 9Q" + (33 + (p - 33) * 0.32) + " 22 " + p + " 27H" + q + "Q" + (33 + (q - 33) * 0.32) + " 22 33 9Z"; a: index % 2 ? "#ffffff" : M.velvet.hi; b: index % 2 ? "#ecd2a4" : M.velvet.lit; y0: 9; y1: 27 } }
            Vec { x: 6; y: 26.6; d: M.scallops(9, 6, 4.4); a: M.brass.lit; b: M.brass.mid; y0: 0; y1: 5 }
            // Flag
            Vec { d: "M33 10V1.6"; line: M.brass.lit; w: 1.4 }
            Vec { readonly property real s: Math.sin(tile.time * 11); d: "M33.4 2C36 " + (0.4 + s) + " 39 " + (3.4 - s) + " 42.4 " + (2 + s) + "V7.4C39 " + (8.8 - s) + " 36 " + (5.8 + s) + " 33.4 7.4Z"; a: M.gold; b: M.orange; y0: 1; y1: 8 }
        }
        Rectangle { x: 1; y: 47.4; width: 64; height: 6; color: "#c98d4a" } }
}

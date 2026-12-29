// Bluetooth, taken at its word.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property bool paired: false
    width: 56; paint: paired ? "#2f9e5a" : "#e6447c"; by: 27
    Layer { depth: 0.5
        Item { x: 28; y: 29 - 1.6 * Math.abs(Math.sin(tile.time * 8)) * tile.live; rotation: 5 * Math.sin(tile.time * 8) * tile.live
            Vec { d: "M0 -14C5 -18.6 16 -17 16.6 -7C17 1 12 5 11 12C10.4 17 9 19.6 6.6 19.6C3.6 19.6 4 11 0 11C-4 11 -3.6 19.6 -6.6 19.6C-9 19.6 -10.4 17 -11 12C-12 5 -17 1 -16.6 -7C-16 -17 -5 -18.6 0 -14Z"; a: "#7ab8ff"; b: "#1f5fd8"; y0: -17; y1: 19 }
            Vec { d: "M-13 -8Q-12 -14 -6 -14"; line: "#c0ffffff"; w: 2.2 }
            Vec { d: "M-4.4 -9.6L4 -2.6L0 1V-15.4L4 -11.6L-4.4 -4.6"; x: 0; y: 3.4; line: "#ffffff"; w: 2 }
            Eyes { y: -4; gap: 17; r: 3.1; at: Qt.point(tile.px, tile.py); wide: Math.sin(tile.time * 2.6) > 0.94 ? 0 : 1 }
            Vec { d: "M-6 6.4Q0 " + (9 + 3 * tile.live) + " 6 6.4"; line: "#0f3a96"; w: 1.6 }
            Vec { y: -16.6 - 2 * tile.live; rotation: 6; d: "M-7 1.6L-8.4 -6L-3.6 -2.4L0 -7.6L3.6 -2.4L8.4 -6L7 1.6Z"; a: "#ffe58a"; b: "#e09a1e"; y0: -7; y1: 2 } } }
    // It brushes
    Layer { depth: 1; opacity: tile.live
        Item { x: 28 + 8 * Math.sin(tile.time * 17); y: 36
            Rectangle { x: 4; y: -1.6; width: 30; height: 3.6; radius: 1.8; color: M.red; antialiasing: true } Rectangle { x: -8; y: -3; width: 13; height: 4; radius: 1.6; color: "white"; antialiasing: true } Repeater { model: 5; Rectangle { required property int index; x: -7 + index * 2.4; y: -7; width: 1.7; height: 4.4; color: index % 2 ? "#8ad8ff" : "white" } } }
        Repeater { model: 9; Rectangle { required property int index; readonly property real p: (index * 0.31 + tile.time * 0.9) % 1; readonly property real d: 2.4 + 5 * M.rnd(index); x: 12 + 32 * M.rnd(index + 7) + 4 * Math.sin(p * 6 + index); y: 38 - 32 * p; width: d; height: d; radius: d / 2; color: "#70ffffff"; antialiasing: true; border { width: 0.8; color: "white" } opacity: 1 - p } } }
    Layer { depth: 1; Repeater { model: 3; Vec { required property int index; x: [10, 47, 44][index]; y: [13, 12, 45][index]; rotation: tile.time * 60; d: M.star(3.6, 0.3, 4); a: "white"; opacity: 0.5 + 0.5 * Math.sin(tile.time * 7 + index * 2) } } }
}

// The memory: an elephant never forgets. It only gets fatter.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property int load: 0
    width: 102; bx: 44; by: 28; paint: M.mix(M.mix("#1f8f88", "#e89a1e", Math.min(1, load / 65)), "#c81f3a", Math.max(0, (load - 65) / 30))
    property real fat: load / 100
    Behavior on fat { Spring { kind: "smooth" } }
    readonly property real w: 19 + 17 * fat + 1.2 * Math.sin(time * 9) * live
    readonly property real h: 13 + 7 * fat + 1.2 * Math.sin(time * 9 + 1.4) * live
    readonly property real cx: 43
    readonly property real cy: 44 - h
    readonly property real chew: (time * 0.9) % 1
    Layer { depth: 0.2
        Rectangle { x: 10; y: 47.4; width: 84; height: 5; radius: 2.5; color: "#40000000" }
        Vec { readonly property real x0: tile.cx - tile.w + 2; d: "M" + x0 + " " + tile.cy + "Q" + (x0 - 7) + " " + (tile.cy + 4) + " " + (x0 - 5 + 3 * Math.sin(tile.time * 7) * tile.live) + " " + (tile.cy + 12); line: "#6a7796"; w: 1.8 }
        Repeater { model: 4; Rectangle { required property int index; readonly property real k: [-0.62, -0.30, 0.34, 0.66][index]; x: tile.cx + k * tile.w - 4.6; y: 38 - (tile.live > 0.01 ? 1.6 * Math.max(0, Math.sin(tile.time * 9 + index * 1.6)) * tile.live : 0); width: 9.2; height: 11; radius: 3; antialiasing: true; color: index % 2 ? "#8492b2" : "#6f7d9e"; Rectangle { x: 1.4; y: 8.4; width: 6.4; height: 2; radius: 1; color: "#dfe4f0" } } }
        Rectangle { x: tile.cx - tile.w; y: tile.cy - tile.h; width: 2 * tile.w; height: 2 * tile.h; radius: tile.h; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#b3bfda" } GradientStop { position: 1; color: "#6f7d9e" } } }
        // The blanket
        Vec { readonly property real q: tile.w * 0.62; x: tile.cx; y: tile.cy - tile.h; d: "M" + -q + " " + 1.4 + "Q0 -2 " + q + " 1.4L" + (q + 1.4) + " " + 1.42 * tile.h + "H" + (-q - 1.4) + "Z"; a: M.velvet.hi; b: M.velvet.mid; y0: 0; y1: 1.4 * tile.h }
        Vec { readonly property real q: tile.w * 0.62 + 1.4; x: tile.cx - q; y: tile.cy + 0.40 * tile.h; d: M.scallops(6, q / 3, 3.4); a: M.gold } }
    Layer { depth: 0.6
        Item { x: tile.cx + tile.w * 0.80 + 2; y: tile.cy - tile.h * 0.30; rotation: 3 * Math.sin(tile.time * 4.5) * tile.live
            // Trunk: down to the peanuts, up to the mouth
            Vec { readonly property real q: tile.live * (0.5 + 0.5 * Math.sin(tile.time * 5.6 - 1.5)); d: "M10 1C" + (18 + 4 * q) + " " + (3 - 2 * q) + " " + (20 + 5 * q) + " " + (14 - 10 * q) + " " + (18 - 1 * q) + " " + (22 - 11 * q) + "C" + (17.4 - 2 * q) + " " + (26 - 13 * q) + " " + (21 - 8 * q) + " " + (27 - 14 * q) + " " + (23 - 11 * q) + " " + (24.6 - 13 * q); line: "#5f6d8e"; w: 7.4 }
            Vec { readonly property real q: tile.live * (0.5 + 0.5 * Math.sin(tile.time * 5.6 - 1.5)); d: "M10 1C" + (18 + 4 * q) + " " + (3 - 2 * q) + " " + (20 + 5 * q) + " " + (14 - 10 * q) + " " + (18 - 1 * q) + " " + (22 - 11 * q) + "C" + (17.4 - 2 * q) + " " + (26 - 13 * q) + " " + (21 - 8 * q) + " " + (27 - 14 * q) + " " + (23 - 11 * q) + " " + (24.6 - 13 * q); line: "#93a0c0"; w: 5.6 }
            Vec { d: "M9 7Q14 10 16.6 6.6"; line: "#fff8e8"; w: 2.6 }
            Rectangle { x: -11; y: -14; width: 26; height: 25; radius: 12.4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#b9c5e0" } GradientStop { position: 1; color: "#7a88aa" } } }
            Eyes { x: 7.6; y: -3; gap: 6.4; r: 2.5; at: Qt.point(tile.hovered ? tile.px : 0.6, 0.5); wide: Math.sin(tile.time * 2) > 0.95 ? 0 : 1 }
            Item { x: -6; y: -4; transform: Scale { xScale: 1 - 0.28 * Math.abs(Math.sin(tile.time * 5)) * tile.live } Vec { d: "M2 -9C-8 -13 -16 -6 -14 3C-13 11 -4 14 1 8C4 4 5 -4 2 -9Z"; a: "#a7b4d2"; b: "#66749a"; y0: -11; y1: 11 } Vec { d: "M0 -5.6C-7 -8 -11.4 -3 -10 2.4C-9 7 -4 8.6 -0.6 5Z"; a: "#ffc0cc"; b: "#e08aa0"; y0: -6; y1: 7 } }
            Vec { x: 3; y: -14; d: "M-5 0.6L0 -8L5 0.6Z"; a: M.gold; b: M.orange; y0: -8; y1: 0 } Rectangle { x: 1.4; y: -24; width: 3.4; height: 3.4; radius: 1.7; color: "white"; antialiasing: true } } }
    Layer { depth: 0.7
        Repeater { model: 4; Vec { required property int index; x: 92 + (index % 2) * 5 - index * 1.4; y: 47.4 - Math.floor(index / 2) * 3.4; rotation: index * 47; d: "M-3.4 0C-3.4 -2.4 -0.8 -2 0 -1.2C0.8 -2 3.4 -2.4 3.4 0C3.4 2.4 0.8 2 0 1.2C-0.8 2 -3.4 2.4 -3.4 0Z"; a: "#f0c078"; b: "#b87a34"; y0: -2; y1: 2; opacity: index === 3 && tile.live > 0.3 ? (Math.sin(tile.time * 5.6 - 1.5) > 0 ? 0 : 1) : 1 } } }
    Layer { depth: 1; Fig { x: tile.cx; y: tile.cy; text: tile.load; size: 21 } }
}

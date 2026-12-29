// The graphics card: eight arms, eight brushes.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property int load: 0
    width: 94; by: 24; paint: M.mix(M.mix("#2467c8", "#e8a01e", Math.min(1, load / 65)), "#c81f3a", Math.max(0, (load - 65) / 30))
    readonly property var colors: [M.red, M.gold, "#46c86a", "#4ab4ff", "#ff8ac8", "#a06aff"]
    // The more there is to do, the more paint is on the canvas
    Layer { depth: -0.6
        Repeater { model: 10; Vec { id: blot; required property int index; readonly property bool on: tile.load > index * 10 || tile.live > 0.1 * index + 0.05; x: 8 + (index * 37) % 82; y: 8 + (index * 23) % 38; rotation: index * 40; scale: on ? 0.8 + 0.5 * M.rnd(index) : 0; Behavior on scale { Spring { kind: "pop" } }
            d: "M0 -6C2 -7 3 -4 5 -4C8 -3 5 0 7 2C8 5 4 4 3 6C1 9 -1 5 -3 5C-6 6 -6 3 -5 1C-8 -1 -5 -3 -4 -3C-4 -6 -1 -5 0 -6Z"; a: tile.colors[blot.index % 6]; opacity: 0.85 } } }
    Layer { depth: 0.4
        Repeater { model: 6
            Item { id: arm; required property int index; readonly property int s: index % 2 ? 1 : -1; readonly property int row: Math.floor(index / 2); readonly property real a: tile.time * (5 + index * 0.7) + index * 1.9
                readonly property real ex: s * [35, 39, 27][row] + 3.4 * Math.cos(a) * tile.live; readonly property real ey: [-15, 5, 15][row] + 4.6 * Math.sin(a) * tile.live
                x: 47; y: 31
                Vec { readonly property string path: "M" + 7 * arm.s + " 6C" + [18, 22, 15][arm.row] * arm.s + " " + [14, 17, 15][arm.row] + " " + (arm.ex - [2, 8, 4][arm.row] * arm.s) + " " + (arm.ey + [16, 9, 6][arm.row]) + " " + arm.ex + " " + arm.ey; id: limb; d: path; line: "#a8246a"; w: 6.6 }
                Vec { d: limb.path; line: "#ff74ae"; w: 4.8 } Vec { y: 0.9; d: limb.path; line: "#ffc2dc"; w: 2; dash: [0.1, 1.6]; opacity: 0.9 }
                Item { visible: arm.row < 2; x: arm.ex; y: arm.ey; rotation: arm.s * (arm.row ? 62 : 24) + 16 * Math.sin(arm.a) * tile.live
                    Rectangle { x: -1.2; y: -9; width: 2.4; height: 15; radius: 1.2; color: "#e0a860"; antialiasing: true } Rectangle { x: -1.9; y: -11; width: 3.8; height: 3.4; color: "#c8ccd8" } Vec { d: "M-2.2 -11Q-2.8 -15 0 -18Q2.8 -15 2.2 -11Z"; a: tile.colors[arm.index % 6] } } } }
        Vec { d: "M29 41C36 36 58 36 65 41C64 50 58 47 55 52H39C36 47 30 50 29 41Z"; a: "#ff74ae"; b: "#c83a80"; y0: 36; y1: 52 }
        // Head and beret
        Item { x: 47; y: 23; transform: Scale { xScale: 1 + 0.03 * Math.sin(tile.time * 9) * tile.live; yScale: 1 - 0.03 * Math.sin(tile.time * 9) * tile.live }
            Vec { d: "M-15 14C-20 6 -20 -16 0 -17C20 -16 20 6 15 14C10 19 -10 19 -15 14Z"; a: "#ff9cc6"; b: "#e04a90"; y0: -17; y1: 18 } Vec { d: "M-12 -6Q-9 -13 -3 -14"; line: "#90ffffff"; w: 2 }
            Eyes { y: 13.4; gap: 15; r: 3.3; at: Qt.point(tile.live > 0.01 && !tile.hovered ? Math.cos(tile.time * 5) : tile.px, tile.py) }
            Vec { d: "M-16 -11C-20 -18 -8 -23 4 -22C16 -21 21 -16 15 -11.6C6 -15.4 -8 -15 -16 -11Z"; a: "#3a3a8c"; b: "#1f1f58"; y0: -22; y1: -11 } Vec { d: "M3 -22L5 -25"; line: "#1f1f58"; w: 1.8 } } }
    Layer { depth: 1; Fig { x: 47; y: 25; text: tile.load; size: 22 } }
}

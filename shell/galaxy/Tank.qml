// The graphics card: the hydrogen tank, filled as far as it is busy.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 78; skyTop: "#0b141c"; skyBottom: "#18262e"
    property real level: load / 100
    Behavior on level { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    property real t0: 0
    NumberAnimation on t0 { running: tile.live > 0.01; from: 0; to: 6.283; duration: 1900; loops: Animation.Infinite }
    readonly property real top_: 43 - 32 * level
    Layer { depth: -0.4; Vec { d: "M-4 18H8V24H-4ZM82 28H70V34H82Z"; a: M.hull.lit; b: M.hull.lo; y0: 18; y1: 34 } }
    Layer { depth: 0.5
        Glow { x: 39; y: 34; r: 38; color: tile.t.glow; core: 0.08 + 0.45 * tile.level }
        Rectangle { x: 13; y: 8; width: 52; height: 36; radius: 9; color: "#0a1219"; antialiasing: true }
        Vec { readonly property real w: 1.6 * tile.live + 0.4; readonly property real s: Math.sin(tile.t0) * w
            visible: tile.level > 0.01
            d: "M14.5 " + tile.top_ + "C24 " + (tile.top_ + 2 * s) + " 30 " + (tile.top_ - 2 * s) + " 39 " + tile.top_ + "S54 " + (tile.top_ + 2 * s) + " 63.5 " + tile.top_ + "V" + Math.max(tile.top_, 35) + "A7.5 7.5 0 0 1 56 42.5H22A7.5 7.5 0 0 1 14.5 " + Math.max(tile.top_, 35) + "Z"; a: tile.t.glow; b: tile.t.lo; y0: tile.top_; y1: 43 }
        Repeater { model: 7; Rectangle { required property int index; readonly property real p: (index * 0.37 + tile.t0 / 6.283) % 1; x: 19 + index * 6.2; y: 41 - (41 - tile.top_) * p; width: index % 2 ? 2 : 3; height: width; radius: 2; color: "white"; opacity: tile.level > 0.08 ? 0.5 * Math.sin(Math.PI * p) : 0 } }
        Vec { d: "M18 11.5H50"; line: "#60ffffff"; w: 1.8 } }
    Layer { depth: 0.8
        Vec { d: "M8 6H16V46H8ZM62 6H70V46H62Z"; a: M.hull.hi; b: M.hull.lo; y0: 6; y1: 46 }
        Vec { d: "M8 6H10.4V46H8ZM62 6H64.4V46H62Z"; a: "#50ffffff" }
        Repeater { model: 4; Rectangle { required property int index; x: index % 2 ? 65.4 : 11.4; y: index > 1 ? 40 : 10; width: 2; height: 2; radius: 1; color: M.hull.deep } } }
    Layer { depth: 1; Fig { x: 39; y: 26; text: tile.load; size: 20 } }
}

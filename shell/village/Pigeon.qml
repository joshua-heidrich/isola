// A carrier pigeon with a scroll at its feet, looking to the right.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: b
    property real flap: 0
    property bool laden: true
    property int dir: 1
    property real size: 1
    width: 0; height: 0
    transform: Scale { xScale: b.dir * b.size; yScale: b.size }
    readonly property real w: Math.sin(flap)
    component Wing: Vec { d: "M-6 0C-12 -10 -22 -24 -38 -32C-34 -24 -34 -20 -36 -15C-30 -14 -28 -10 -30 -6C-22 -6 -20 -2 -20 2C-12 4 -2 6 8 3Z" }
    Wing { a: "#8d99a6"; b: "#5e6a78"; y0: -32; y1: 4; x: 4; y: -5; transform: Scale { origin.y: 0; yScale: b.w * 0.95 + 0.1 } }
    Vec { d: "M-20 1C-30 0 -38 4 -46 10C-38 12 -30 12 -22 9Z"; a: "#a9b4c0"; b: "#6b7683"; y0: 0; y1: 12 }
    Vec { d: "M-24 4C-16 -8 0 -12 12 -12C16 -18 26 -19 30 -12L36 -9L30 -7C28 4 14 14 -2 13C-12 12 -20 9 -24 4Z"; a: "#cfd8e0"; b: "#8390a0"; y0: -16; y1: 13 }
    Vec { d: "M13 -12C16 -18 26 -19 30 -12L30 -7C28 -3 24 0 20 1C15 -2 12 -7 13 -12Z"; a: "#5f8f82"; b: "#57607a"; y0: -17; y1: 1 }
    Rectangle { x: 23; y: -14; width: 3.4; height: 3.4; radius: 1.7; color: "#e8842a"; Rectangle { x: 0.9; y: 0.9; width: 1.6; height: 1.6; radius: 0.8; color: "black" } }
    Item { visible: b.laden; x: 0; y: 20
        Vec { d: "M-2 -8L-4 0M4 -8L6 0"; line: "#d8743a"; w: 1.6 }
        Rectangle { x: -11; y: -2; width: 24; height: 8; radius: 4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.page.hi } GradientStop { position: 1; color: M.page.lo } } }
        Rectangle { x: -1.5; y: -2.5; width: 5; height: 9; color: "#a8342a" } }
    Wing { a: "#e2e9ef"; b: "#94a0ae"; y0: -32; y1: 4; x: -2; y: -4; transform: Scale { origin.y: 0; yScale: b.w } }
}

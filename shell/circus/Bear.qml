// A bear on a unicycle, about 120 high; the origin is the hub of the wheel.
// The wheel is a gear.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: b
    property real turn: 0                // of the pedals, radians
    property int dir: 1
    property real joy: 0
    width: 0; height: 0
    transform: Scale { xScale: b.dir }
    readonly property string cog: { let p = ""; const n = 10; for (let i = 0; i < n; i++) { const a = i * 2 * Math.PI / n, s = Math.PI / n, q = [[18, -0.95], [23, -0.5], [23, 0.5], [18, 0.95]]; for (const v of q) p += (p === "" ? "M" : "L") + (Math.cos(a + v[1] * s) * v[0]).toFixed(2) + " " + (Math.sin(a + v[1] * s) * v[0]).toFixed(2); } return p + "ZM12 0A12 12 0 1 0 -12 0A12 12 0 1 0 12 0Z"; }
    component Leg: Item { id: leg; property real a; property color c: "#8a5228"; readonly property real fx: 9 * Math.cos(a); readonly property real fy: 9 * Math.sin(a)
        Vec { d: "M0 0L" + leg.fx + " " + leg.fy; line: "#5a6070"; w: 3 }
        Vec { readonly property real kx: 15 + leg.fx * 0.4; readonly property real ky: -21 + leg.fy * 0.5; d: "M-1 -34L" + kx + " " + ky + "L" + (leg.fx + 1) + " " + (leg.fy - 5); line: leg.c; w: 10 }
        Rectangle { x: leg.fx - 4; y: leg.fy - 6; width: 14; height: 7.4; radius: 3.7; color: Qt.darker(leg.c, 1.4); antialiasing: true } }
    Leg { a: b.turn + 3.14; c: "#6e3e1c" }
    Item { rotation: b.turn * 57.3; Vec { x: 0.8; y: 1.2; d: b.cog; a: "#60200800" } Vec { d: b.cog; a: "#eef2f8"; b: "#8d97ab"; y0: -23; y1: 23 } Repeater { model: 3; Vec { required property int index; rotation: index * 60; d: "M-12 0H12"; line: "#aab4c6"; w: 2 } } }
    Rectangle { x: -4; y: -4; width: 8; height: 8; radius: 4; color: M.red; antialiasing: true }
    Vec { d: "M0 0V-32"; line: "#c8ccd8"; w: 3.6 } Vec { d: "M-10 -35Q0 -31 11 -36"; line: "#3a2a4a"; w: 5 }
    // Arms out, for the balance
    Vec { d: "M-6 -62Q-24 " + (-64 + 5 * Math.sin(b.turn)) + " -33 " + (-74 + 9 * Math.sin(b.turn) - 10 * b.joy); line: "#6e3e1c"; w: 10 }
    Vec { d: "M-15 -36C-20 -52 -14 -70 0 -70C14 -70 20 -52 15 -36C8 -32 -8 -32 -15 -36Z"; a: "#a8683a"; b: "#6e3e1c"; y0: -70; y1: -33 } Vec { d: "M-6 -36C-9 -48 -4 -60 5 -60C14 -58 16 -46 13 -36C8 -33.6 -2 -33.6 -6 -36Z"; a: "#e8bc8a"; b: "#c08a54"; y0: -60; y1: -34 }
    Vec { d: "M-15.6 -45H15.8L15 -36C8 -32 -8 -32 -15 -36Z"; a: M.velvet.hi; b: M.velvet.mid; y0: -45; y1: -33 } Vec { x: 0; y: -39.4; d: M.star(3.4, 0.45); a: M.gold }
    Vec { d: "M8 -62Q24 " + (-60 - 5 * Math.sin(b.turn)) + " 34 " + (-68 - 9 * Math.sin(b.turn) - 12 * b.joy); line: "#8a5228"; w: 10 }
    // Ruff and head
    Repeater { model: 7; Rectangle { required property int index; x: -17 + index * 5; y: -72 + 1.6 * (index % 2); width: 8; height: 8; radius: 4; antialiasing: true; color: index % 2 ? "#ffffff" : "#ffd0dc" } }
    Bearhead { x: 2; y: -86; rotation: 4 * Math.sin(b.turn * 0.5); joy: b.joy }
}

// The way to the internet: a beacon. It burns while there is a link, and sends
// rings into the night over the air.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property string kind: "ethernet"     // ethernet | wifi | none
    readonly property bool lit: kind !== "none"
    width: 58
    skyTop: "#16203c"; skyBottom: lit ? "#5d4a55" : "#2c3042"
    property real t0: 0
    NumberAnimation on t0 { running: tile.live > 0.01; from: 0; to: 6.283; duration: 1200; loops: Animation.Infinite; onStopped: tile.t0 = 0 }
    Layer { depth: -0.8
        Vec { d: "M-4 42L8 32L17 37L28 29L41 38L50 33L64 41V56H-4Z"; a: "#2c3a55"; b: "#1b2438"; y0: 28; y1: 50 }
        Repeater { model: [[8, 30.5], [50, 31.5]]; Glow { required property var modelData; required property int index; visible: tile.lit; x: modelData[0]; y: modelData[1]; r: 6; color: "#ffb347"; core: 0.75 + 0.25 * Math.sin(tile.t0 + index * 3) * tile.live } } }
    Layer { depth: 0
        Glow { visible: tile.lit; x: 29; y: 15; r: 30; color: "#ffab45"; core: 0.75 }
        Repeater { model: tile.kind === "wifi" ? 2 : 0; Vec { required property int index; readonly property real r: 14 + 7 * index; x: 29; y: 16; d: "M" + -r * 0.86 + " " + -r * 0.5 + "A" + r + " " + r + " 0 0 0 " + -r * 0.86 + " " + r * 0.5 + "M" + r * 0.86 + " " + -r * 0.5 + "A" + r + " " + r + " 0 0 1 " + r * 0.86 + " " + r * 0.5; line: "#ffd58a"; w: 2.2; opacity: 0.75 - 0.25 * index + 0.25 * tile.live * Math.sin(tile.t0 * 2 - index) } } }
    Layer { depth: 0.6
        Vec { d: "M22 50L24 26H34L36 50Z"; a: M.stone.hi; b: M.stone.lo; y0: 26; y1: 50 }
        Vec { d: "M30 26H34L36 50H30Z"; a: "#38000000" }
        Vec { d: "M24 32H28M30 36H34M23.6 40H27M30 44H35"; line: "#40000000"; w: 0.8 }
        Vec { d: M.tower(20.5, 37.5, 21.5, 27, 4, 2.2); a: M.stone.hi; b: M.stone.mid; y0: 21; y1: 27 }
        Rectangle { x: 27.6; y: 37; width: 2.6; height: 5; radius: 1.3; color: M.stone.deep }
        Item { visible: tile.lit; x: 29; y: 21.5
            Vec { d: "M-6 0C-8 -6 -3 -8 -4 -13C0 -10 0 -7 0.5 -6C2 -9 2 -13 1 -16C6 -12 8 -5 5.6 0Z"; a: "#ff9a34"; b: "#e8501e"; y0: -16; y1: 0; transform: Scale { yScale: 1 + 0.12 * tile.live * Math.sin(tile.t0 * 2) } }
            Vec { d: "M-3 0C-4 -4 -1 -5 0 -9C3 -6 4 -3 3 0Z"; a: "#fff3b8"; b: "#ffcf52"; y0: -9; y1: 0 } }
        Vec { visible: !tile.lit; x: 29; y: 20; d: "M0 0C-4 -4 4 -8 0 -13"; line: "#80a0a0a8"; w: 1.8 } }
}

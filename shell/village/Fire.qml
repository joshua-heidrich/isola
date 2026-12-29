// Stay awake: the watch fire burns. Out, it glows under the ashes.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property bool on: false
    width: 60
    skyTop: "#131a30"; skyBottom: M.mix("#241a1c", "#5a2c14", heat)
    property real heat: on ? 1 : 0
    Behavior on heat { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    property real t0: 0
    NumberAnimation on t0 { running: tile.live > 0.01; from: 0; to: 6.283; duration: 1100; loops: Animation.Infinite }
    function flick(k) { return tile.live * Math.sin(t0 * (1 + k % 2) + k * 2.1); }
    Layer { depth: -0.8; Repeater { model: 9; Rectangle { required property int index; x: (index * 23 + 9) % 54 + 3; y: (index * 13 + 7) % 22 + 4; width: index % 3 ? 1.2 : 1.8; height: width; radius: 1; color: "#fff1cf"; opacity: 0.6 } } }
    Layer { depth: 0.1; Glow { x: 30; y: 34; r: 32 + 2 * tile.flick(1); color: "#ff9a3c"; core: 0.22 + 0.55 * tile.heat } }
    Layer { depth: 0.5
        Item { x: 30; y: 42; scale: tile.heat; opacity: tile.heat
            Vec { d: "M-13 0C-16 -11 -8 -14 -9 -24C-3 -20 -2 -15 -2.5 -11C1 -16 1.5 -25 -1 -33C8 -27 11 -19 9 -13C11 -14 12 -17 12 -19C16 -11 14 -4 11 0Z"; a: "#ff8a2a"; b: "#e2421a"; y0: -33; y1: 0; transform: Scale { yScale: 1 + 0.07 * tile.flick(1); xScale: 1 + 0.05 * tile.flick(2) } }
            Vec { d: "M-8 0C-10 -8 -5 -10 -5.5 -16C-1 -13 0 -9 0 -7C3 -11 4 -16 3 -21C8 -16 9 -8 7 0Z"; a: "#ffc64a"; b: "#ff8a2a"; y0: -21; y1: 0; transform: Scale { yScale: 1 + 0.10 * tile.flick(3) } }
            Vec { d: "M-4 0C-5 -5 -1 -7 0 -12C4 -8 5 -4 4 0Z"; a: "#fff6c8"; b: "#ffd85e"; y0: -12; y1: 0; transform: Scale { yScale: 1 + 0.14 * tile.flick(4) } } }
        Repeater { model: 2; Vec { required property int index; x: 26 + index * 8; y: 34; opacity: (1 - tile.heat) * 0.5; d: "M0 0C-4 -5 4 -9 0 -15C-2 -19 2 -21 1 -24"; line: "#b8b0a8"; w: 1.6; transform: Translate { y: -2 * tile.live * (1 + index) } } } }
    Layer { depth: 0.8
        Item { x: 30; y: 43
            Repeater { model: [-20, 20]; Item { required property int modelData; rotation: modelData
                Rectangle { x: -18; y: -3; width: 36; height: 6; radius: 3; gradient: Gradient { GradientStop { position: 0; color: M.wood.lit } GradientStop { position: 1; color: M.wood.deep } } }
                Rectangle { x: -7; y: -2.6; width: 14; height: 2.6; radius: 1.3; color: "#ff7a2e"; opacity: 0.55 + 0.35 * tile.heat } } } }
        Repeater { model: [[8, 46, 4], [16, 48, 3.4], [44, 48, 3.6], [52, 46, 4]]; Rectangle { required property var modelData; x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]; width: 2 * modelData[2]; height: 1.7 * modelData[2]; radius: modelData[2]; gradient: Gradient { GradientStop { position: 0; color: M.stone.mid } GradientStop { position: 1; color: M.stone.deep } } } } }
}

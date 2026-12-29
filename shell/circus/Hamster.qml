// The processor: a hamster in its wheel. It runs as fast as the machine has to.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property int load: 0
    width: 76; by: 27; paint: M.mix(M.mix("#3aa655", "#f0a020", Math.min(1, load / 60)), "#d8203a", Math.max(0, (load - 60) / 35))
    property real gait: 0
    // On its own it moves like an old cartoon, a few drawings a second
    Timer { interval: 125; repeat: true; running: tile.visible && !tile.bare && tile.load > 4 && tile.live < 0.01; onTriggered: tile.gait += 0.125 * (3 + 0.14 * tile.load) }
    FrameAnimation { running: tile.live > 0.01; onTriggered: tile.gait += frameTime * (6 + 0.3 * tile.load) }
    readonly property bool hot: load > 80
    Layer { depth: -0.2
        Vec { d: "M38 27L24 54M38 27L52 54"; line: "#6a4a86"; w: 3.4 } }
    Layer { depth: 0.3
        Item { x: 38; y: 25; rotation: -tile.gait * 26
            Rectangle { x: -22.4; y: -22.4; width: 44.8; height: 44.8; radius: 22.4; color: "#24000010"; antialiasing: true; border { width: 3.4; color: "#fff2d6" } }
            Repeater { model: 16; Item { required property int index; rotation: index * 22.5; Rectangle { x: -1.1; y: -22; width: 2.2; height: 5; radius: 1.1; color: index % 2 ? M.red : "#fff2d6"; antialiasing: true } } }
            Repeater { model: 3; Vec { required property int index; rotation: index * 60; d: "M-20 0H20"; line: "#48fff2d6"; w: 1.6 } } } }
    Layer { depth: 0.6
        Item { x: 38; y: 44 - 0.8 * Math.abs(Math.sin(tile.gait * 2)); scale: 0.92
            component Leg: Vec { property real a; rotation: 46 * Math.sin(a); d: "M0 0V5.4L2.6 6.2"; line: "#f0b8a0"; w: 2.4 }
            Leg { x: -6; y: -5; a: tile.gait * 2 } Leg { x: 7; y: -5; a: tile.gait * 2 + 2 }
            Vec { d: "M-13 -5C-14 -13 -6 -16.4 1 -15.6C5 -20 13 -20 16 -14.6C18.6 -12 18 -8.4 14.4 -7.4C11 -3.4 5 -2.6 -1 -2.6C-7 -2.6 -12 -2.4 -13 -5Z"; a: "#ffb45e"; b: "#d9772a"; y0: -18; y1: -3 }
            Vec { d: "M-8 -4C-4 -8 6 -8 13 -8.4C10 -4 5 -2.6 -1 -2.6C-4 -2.6 -7 -3 -8 -4Z"; a: "#fff0dc" }
            Leg { x: -4; y: -4; a: tile.gait * 2 + 3.14 } Leg { x: 9; y: -5; a: tile.gait * 2 + 5.1 }
            Rectangle { x: 3; y: -21.6; width: 6; height: 6; radius: 3; color: "#e08a3a"; antialiasing: true } Rectangle { x: 4.4; y: -20.2; width: 3.2; height: 3.2; radius: 1.6; color: "#ffb8a8"; antialiasing: true }
            Rectangle { x: 10; y: -15.6; width: 3.4; height: 3.8; radius: 1.7; color: "#20100a"; antialiasing: true } Rectangle { x: 11.6; y: -15; width: 1.2; height: 1.2; radius: 0.6; color: "white" } Rectangle { x: 16; y: -12.6; width: 2.4; height: 2; radius: 1; color: "#ff6a7a" }
            Vec { d: "M4 -17.6L15 -17"; line: M.red; w: 2.2 }
            Repeater { model: tile.hot || tile.live > 0.5 ? 3 : 0; Vec { required property int index; readonly property real p: (tile.gait * 0.13 + index / 3) % 1; x: 2 - 14 * p; y: -18 - 6 * p + 14 * p * p; d: "M0 -2.4C1.4 -0.6 1.6 0.4 0 1.4C-1.6 0.4 -1.4 -0.6 0 -2.4Z"; a: "#c8f0ff"; opacity: 1 - p } } } }
    Layer { depth: 1; Fig { x: 38; y: 17; text: tile.load; size: 21 } }
}

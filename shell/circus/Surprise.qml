// The software: a box with somebody in it. `open` lets him out.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: box
    property Item tile
    readonly property real o: Math.max(0, tile?.open ?? 0)
    readonly property var t: tile?.t ?? ({ hi: "white", mid: "gray", lo: "black", glow: "white" })
    property real wag: 0
    NumberAnimation on wag { running: (box.tile?.live ?? 0) > 0.3 || box.o > 0.5; from: 0; to: 6.283; duration: 620; loops: Animation.Infinite }
    // The spring and the jester on it
    Item { x: 34; y: 19; rotation: 9 * Math.sin(box.wag) * box.o; visible: box.o > 0.03; scale: Math.min(1, 0.5 + 0.5 * box.o)
        Vec { readonly property real l: 11 * box.o; d: { let p = "M0 0"; for (let i = 1; i <= 8; i++) p += "L" + (i % 2 ? 5 : -5) + " " + (-l * i / 8).toFixed(1); return p; } line: "#e8ecf4"; w: 1.6 }
        Item { y: -11 * box.o - 2; scale: 0.52
            Vec { d: "M-12 -10C-24 -16 -26 -6 -25 1C-20 -4 -14 -2 -10 -2ZM12 -10C24 -16 26 -6 25 1C20 -4 14 -2 10 -2Z"; a: M.purple; b: "#4a1f96"; y0: -14; y1: 2 } Vec { d: "M-13 -6C-12 -20 -5 -26 0 -30C5 -26 12 -20 13 -6Z"; a: M.gold; b: M.orange; y0: -28; y1: -6 }
            Repeater { model: [[-25, 2], [25, 2], [0, -31]]; Rectangle { required property var modelData; x: modelData[0] - 3.4; y: modelData[1] - 3.4; width: 6.8; height: 6.8; radius: 3.4; color: M.red; antialiasing: true; border { width: 1; color: "#7a0c20" } } }
            Rectangle { x: -11.6; y: -11; width: 23.2; height: 22; radius: 11; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff6ea" } GradientStop { position: 1; color: "#ecc9b0" } } }
            Eyes { y: -2; gap: 10; r: 3.2 } Rectangle { x: -3; y: -1; width: 6; height: 6; radius: 3; color: M.red; antialiasing: true } Vec { d: "M-7 4.6Q0 13 7 4.6Q0 7 -7 4.6Z"; a: "#a81230" } } }
    // Lid
    Item { x: 9; y: 14; rotation: -116 * Math.min(1, box.o); Vec { d: "M-1.6 -4H51.6V2H-1.6Z"; a: box.t.glow; b: box.t.mid; y0: -4; y1: 2 } Vec { d: "M-1.6 -4H51.6"; line: "#a0ffffff"; w: 1 } }
    // Box
    Vec { d: "M9 16H59V54H9Z"; a: box.t.hi; b: box.t.lo; y0: 21; y1: 52 }
    Repeater { model: 4; Vec { required property int index; d: "M" + (9 + index * 14) + " 16H" + (16 + index * 14) + "L" + Math.min(59, 9 + index * 14) + " 54H" + Math.max(9, 2 + index * 14) + "Z"; a: "#ffffff"; opacity: index < 4 ? 0.16 : 0 } }
    Vec { d: "M9 16H59V54H9Z"; line: M.brass.lit; w: 1.4 } Vec { d: "M9 16H59"; line: M.brass.hi; w: 2 }
    Rectangle { x: 21; y: 24.6; width: 26; height: 20; radius: 6; color: "#90200814"; antialiasing: true }
    // Crank
    Item { x: 59; y: 36; rotation: 57.3 * box.wag * ((box.tile?.live ?? 0) > 0.3 || box.o > 0.5 ? 1 : 0); Vec { d: "M0 0V-7.4"; line: M.brass.lit; w: 2.2 } Rectangle { x: -2.4; y: -10; width: 4.8; height: 4.8; radius: 2.4; color: M.red; antialiasing: true } }
}

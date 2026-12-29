// A hand cart with a load: 0 wood, 1 wheat, 2 gold.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: c
    property real turn: 0
    property int load: 0
    property int dir: 1
    property real size: 1
    width: 0; height: 0
    transform: Scale { xScale: c.dir * c.size; yScale: c.size }
    Rectangle { x: -34; y: -3; width: 70; height: 7; radius: 3.5; color: "#38000000" }
    Item { visible: c.load === 0; Repeater { model: 6; Item { required property int index; x: -20 + (index % 3) * 13 + (index > 2 ? 6 : 0); y: index > 2 ? -45 : -35; visible: index < 5
        Rectangle { x: -7; y: -7; width: 14; height: 14; radius: 7; color: "#5a3a1c"; antialiasing: true } Rectangle { x: -5.4; y: -5.4; width: 10.8; height: 10.8; radius: 5.4; color: "#d9a866"; antialiasing: true }
        Rectangle { x: -3; y: -3; width: 6; height: 6; radius: 3; color: "transparent"; border { width: 1; color: "#a8763c" } } } } }
    Item { visible: c.load === 1; Repeater { model: 7; Item { required property int index; x: -22 + index * 7; y: -30; rotation: -26 + index * 9
        Rectangle { x: -1; y: -14; width: 2; height: 16; color: "#c99a34" } Repeater { model: 5; Vec { required property int index; y: -13 - index * 4; d: "M0 2C-5 0 -5 -4 -3 -7C-1 -5 0 -3 0 2C0 -3 1 -5 3 -7C5 -4 5 0 0 2Z"; a: "#ffe08a"; b: "#d29a2c"; y0: -6; y1: 2 } } } } }
    Item { visible: c.load === 2; Vec { d: "M-28 -28C-22 -42 -12 -40 -6 -50C2 -56 10 -44 16 -44C24 -42 26 -34 28 -28Z"; a: "#ffe78c"; b: "#c98a1c"; y0: -52; y1: -28 }
        Repeater { model: 9; Rectangle { required property int index; x: -20 + (index * 17) % 40; y: -46 + (index * 7) % 15; width: 6; height: 5; radius: 2.5; color: index % 2 ? "#fff3b8" : "#e0a52e"; antialiasing: true } } }
    Vec { d: "M-34 -32H34L29 -12H-29Z"; a: M.wood.hi; b: M.wood.lo; y0: -32; y1: -12 }
    Vec { d: "M-32.6 -25.6H32.6M-31 -18.8H31"; line: M.wood.deep; w: 1.3 }
    Vec { d: "M29 -20L64 -30"; line: M.wood.mid; w: 4.2 }
    Item { x: 0; y: -11; rotation: c.turn
        Rectangle { x: -13; y: -13; width: 26; height: 26; radius: 13; color: "transparent"; border { width: 4; color: "#5a3a1c" } antialiasing: true }
        Repeater { model: 4; Rectangle { required property int index; x: -11; y: -1.3; width: 22; height: 2.6; rotation: index * 45; color: "#8a5a2e"; antialiasing: true } }
        Rectangle { x: -4; y: -4; width: 8; height: 8; radius: 4; color: M.gold.mid; antialiasing: true } }
}

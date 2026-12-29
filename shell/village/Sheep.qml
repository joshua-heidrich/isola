import QtQuick
import "../tiles"
Item {
    id: s
    property real step: 0
    property int dir: 1
    property real size: 1
    width: 0; height: 0
    transform: Scale { xScale: s.dir * s.size; yScale: s.size }
    Rectangle { x: -22; y: -3; width: 46; height: 6; radius: 3; color: "#38000000" }
    Repeater { model: 4; Vec { required property int index; x: [-13, -8, 9, 14][index]; y: -14; rotation: 36 * Math.sin(s.step + (index % 2) * 3.14 + (index > 1 ? 1 : 0)); d: "M-2 0L-1.6 13H1.8L2 0Z"; a: index % 2 ? "#3a322c" : "#241e1a" } }
    Item { y: -3 * Math.abs(Math.sin(s.step))
        Vec { d: "M-22 -20C-28 -24 -24 -32 -18 -31C-17 -38 -8 -40 -4 -36C0 -41 9 -40 11 -35C18 -37 23 -30 19 -25C24 -20 19 -12 13 -14C10 -9 2 -9 -1 -12C-5 -8 -13 -9 -14 -13C-20 -11 -25 -15 -22 -20Z"; a: "#fffdf4"; b: "#c9bfa6"; y0: -40; y1: -10 }
        Item { x: 20; y: -28; rotation: 6 * Math.sin(s.step * 2)
            Vec { d: "M-6 -6C-2 -10 6 -9 10 -3C13 1 12 5 8 5C3 6 -5 4 -7 -1Z"; a: "#4a4038"; b: "#2c2520"; y0: -9; y1: 6 }
            Vec { d: "M-4 -5C-9 -7 -12 -4 -12 -1C-9 0 -6 -1 -4 -3Z"; a: "#5a4e44" }
            Rectangle { x: 2.4; y: -5; width: 3; height: 3.4; radius: 1.5; color: "white"; Rectangle { x: 1.2; y: 1; width: 1.6; height: 1.8; radius: 0.8; color: "black" } } } }
}

import QtQuick
import "../tiles"
Item {
    id: u
    property real time: 0
    property real size: 1
    property real ray: 0                 // length of the ray, upwards when negative
    width: 0; height: 0; scale: size
    Item { visible: u.ray !== 0; transform: Scale { yScale: u.ray / 100 }
        Vec { d: "M-16 4L-52 100H52L16 4Z"; a: "#b07fffc8"; b: "#107fffc8"; y0: 4; y1: 100 }
        Repeater { model: 4; Rectangle { required property int index; readonly property real q: (u.time * 1.4 + index / 4) % 1; readonly property real w: 32 + 72 * q; x: -w / 2; y: 6 + 92 * q; width: w; height: 3; radius: 1.5; color: "#d8ffee"; opacity: 0.7 * (1 - q) } } }
    Vec { d: "M-22 -8C-20 -30 20 -30 22 -8Z"; a: "#d0c8fff2"; b: "#805fc0b0"; y0: -28; y1: -8 }
    // Its pilot
    Item { y: -9; rotation: 7 * Math.sin(u.time * 5)
        Vec { d: "M-6 0C-7 -5 -9 -8 -8 -12C-7 -17 7 -17 8 -12C9 -8 7 -5 6 0Z"; a: "#a8e86a"; b: "#5c9a34"; y0: -16; y1: 0 }
        Vec { d: "M-6.4 -11C-3 -12 -1.4 -9 -1.6 -7C-4.6 -6.6 -6.4 -8.6 -6.4 -11ZM6.4 -11C3 -12 1.4 -9 1.6 -7C4.6 -6.6 6.4 -8.6 6.4 -11Z"; a: "#10180a" } }
    Vec { d: "M-14 -20Q-8 -27 2 -26"; line: "#c0ffffff"; w: 2.4 }
    Vec { d: "M-58 0C-50 -10 -24 -12 0 -12C24 -12 50 -10 58 0C48 10 24 13 0 13C-24 13 -48 10 -58 0Z"; a: "#eef4fa"; b: "#4e5f78"; y0: -12; y1: 13 }
    Vec { d: "M-58 0C-40 5 40 5 58 0C48 10 24 13 0 13C-24 13 -48 10 -58 0Z"; a: "#7d90a8"; b: "#36445a"; y0: 0; y1: 13 }
    Repeater { model: 7; Item { required property int index; x: -42 + index * 14; y: 3 + 3.4 * (1 - Math.pow((index - 3) / 3.4, 2))
        readonly property bool lit: Math.floor(u.time * 9 + index) % 3 === 0
        Rectangle { x: -3.2; y: -3.2; width: 6.4; height: 6.4; radius: 3.2; antialiasing: true; color: parent.lit ? "#fff3a8" : "#d8743a" } Glow { visible: parent.lit; r: 15; color: "#ffe27a"; core: 0.8 } } }
}

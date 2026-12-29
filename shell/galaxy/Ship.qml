// A ship looking to the right: 0 fighter, 1 cruiser, 2 freighter.
import QtQuick
import "../tiles"
Item {
    id: s
    property int kind: 0
    property int dir: 1
    property real size: 1
    property real burn: 1                // length of the flame
    property real time: 0
    property color stripe: "#4aa8f0"
    width: 0; height: 0
    transform: Scale { xScale: s.dir * s.size; yScale: s.size }
    component Flame: Item { id: f; property real r: 8; property real long: 60
        Vec { d: "M0 " + -f.r + "C" + -f.long * 0.4 + " " + -f.r * 1.1 + " " + -f.long + " " + -f.r * 0.3 + " " + -f.long + " 0C" + -f.long + " " + f.r * 0.3 + " " + -f.long * 0.4 + " " + f.r * 1.1 + " 0 " + f.r + "Z"; a: "#8a59b8ff"; transform: Scale { xScale: s.burn * (0.9 + 0.12 * Math.sin(s.time * 60)) } }
        Vec { d: "M0 " + -f.r * 0.55 + "C" + -f.long * 0.3 + " " + -f.r * 0.5 + " " + -f.long * 0.6 + " 0 " + -f.long * 0.6 + " 0C" + -f.long * 0.6 + " 0 " + -f.long * 0.3 + " " + f.r * 0.5 + " 0 " + f.r * 0.55 + "Z"; a: "#f2fbff"; transform: Scale { xScale: s.burn * (0.95 + 0.15 * Math.sin(s.time * 83)) } }
        Glow { r: 4 * f.r; color: "#7cc8ff"; core: 0.7 } }
    Item { visible: s.kind === 0
        Flame { x: -34; y: -5; r: 5; long: 70 } Flame { x: -34; y: 6; r: 5; long: 70 }
        Vec { d: "M-22 -8L-34 -34L-18 -30L14 -9Z"; a: "#a9bccf"; b: "#50627a"; y0: -34; y1: -8 }
        Vec { d: "M-36 -11L6 -13C30 -11 48 -4 62 1C48 6 28 11 4 12L-36 11Z"; a: "#f0f5fa"; b: "#5e7189"; y0: -13; y1: 12 }
        Vec { d: "M-24 7L-40 30L-20 27L18 8Z"; a: "#8195ab"; b: "#36455a"; y0: 7; y1: 30 }
        Vec { d: "M8 -10C20 -10 30 -6 34 -2H6Z"; a: "#8fe4ff"; b: "#1d5b86"; y0: -10; y1: -2 }
        Vec { d: "M-30 -1.6H50L58 1H-30Z"; a: s.stripe } }
    Item { visible: s.kind === 1
        Flame { x: -96; y: -9; r: 8; long: 110 } Flame { x: -96; y: 9; r: 8; long: 110 }
        Vec { d: "M-58 -18L-70 -46H-40L-14 -20Z"; a: "#94a9bf"; b: "#46586f"; y0: -46; y1: -18 }
        Vec { d: "M-98 -20L-20 -24C40 -20 96 -8 128 2C92 14 40 22 -20 22L-98 20Z"; a: "#e9f0f7"; b: "#4d5f77"; y0: -24; y1: 22 }
        Vec { d: "M-98 2H122C92 14 40 22 -20 22L-98 20Z"; a: "#8ca1b7"; b: "#3a4a5f"; y0: 2; y1: 22 }
        Vec { d: "M-26 -23L-18 -36H8L22 -20Z"; a: "#d3dfeb"; b: "#71859d"; y0: -36; y1: -20 }
        Repeater { model: 14; Rectangle { required property int index; x: -80 + index * 11; y: -8 + (index % 2) * 1; width: 5; height: 3.4; radius: 1; color: index % 4 ? "#9fe6ff" : "#ffd98a" } }
        Vec { d: "M-90 5H104L92 9H-90Z"; a: s.stripe } Vec { d: "M-14 -30H4L9 -26H-16Z"; a: "#8fe4ff" } }
    Item { visible: s.kind === 2
        Flame { x: -104; y: 0; r: 13; long: 90 }
        Vec { d: "M-106 -16H-84V18H-106Z"; a: "#7f94ab"; b: "#33435a"; y0: -16; y1: 18 }
        Vec { d: "M-86 -6H60V8H-86Z"; a: "#9db1c5"; b: "#4a5d74"; y0: -6; y1: 8 }
        Repeater { model: 4; Item { required property int index; x: -80 + index * 33
            Repeater { model: 2; Vec { required property int index; y: index ? 7 : -27; d: "M0 3Q0 0 3 0H27Q30 0 30 3V18Q30 21 27 21H3Q0 21 0 18Z"; readonly property color c: ["#e0903a", "#4a90d0", "#6fb05a", "#c85a5a"][(parent.index + index * 2) % 4]; a: Qt.lighter(c, 1.2); b: Qt.darker(c, 1.7); y0: 0; y1: 21 } }
            Repeater { model: 3; Rectangle { required property int index; x: 6 + index * 8; y: -24; width: 1.6; height: 15; color: "#50000000" } } } }
        Vec { d: "M52 -20H84C98 -16 106 -6 108 4C106 14 96 20 84 20H52Z"; a: "#eef4fa"; b: "#5c6f87"; y0: -20; y1: 20 }
        Vec { d: "M76 -13H86C94 -10 98 -5 100 0H76Z"; a: "#a4ecff"; b: "#20618c"; y0: -13; y1: 0 } }
}

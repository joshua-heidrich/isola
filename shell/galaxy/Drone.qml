// A construction drone, about 90 wide, its welder pointing down.
import QtQuick
import "../tiles"
Item {
    id: d
    property real spin: 0
    property real size: 1
    property color lamp: "#7fe0ff"
    property real beam: 0                // length of the ray, 0: off
    width: 0; height: 0
    scale: size
    Item { visible: d.beam > 0; y: 20
        Rectangle { x: -7; width: 14; height: d.beam; gradient: Gradient { GradientStop { position: 0; color: "#107fe0ff" } GradientStop { position: 1; color: "#667fe0ff" } } }
        Rectangle { x: -1.6; width: 3.2; height: d.beam; radius: 1.6; color: "#e8fbff" }
        Glow { y: d.beam; r: 42 + 8 * Math.sin(d.spin * 3); color: "#bff2ff"; core: 0.95 }
        Repeater { model: 9; Rectangle { required property int index; readonly property real q: (d.spin * 0.35 + index * 0.618) % 1; readonly property real a: -2.8 + index * 0.31
            x: Math.cos(a) * 70 * q; y: d.beam + Math.sin(a) * 60 * q + 70 * q * q; width: 5 * (1 - q) + 1; height: width; radius: width / 2; color: index % 2 ? "#ffd27a" : "#eafcff"; opacity: 1 - q } } }
    Repeater { model: 2; Item { required property int index; x: index ? 34 : -34; y: -9
        Vec { d: "M-3 0H3L2 10H-2Z"; a: "#65788c" }
        Rectangle { x: -20; y: -4; width: 40; height: 5; radius: 2.5; color: "#3a4a5c"; opacity: 0.45 }
        Rectangle { readonly property real w: 20 * Math.abs(Math.cos(d.spin * 2 + parent.index)) + 2; x: -w; y: -3.4; width: 2 * w; height: 3.4; radius: 1.7; color: "#cfdeea" } } }
    Vec { d: "M-40 2L-16 -4H16L40 2L38 8H-38Z"; a: "#8296ab"; b: "#3d4c5d"; y0: -4; y1: 8 }
    Vec { d: "M-19 -9Q-17 -17 -8 -17H8Q17 -17 19 -9L22 6Q18 16 0 17Q-18 16 -22 6Z"; a: "#dfe8f1"; b: "#61738a"; y0: -17; y1: 17 }
    Vec { d: "M-14 -6Q-12 -12 -6 -12H6Q12 -12 14 -6L12 1H-12Z"; a: "#0d1a28"; b: "#1c3850"; y0: -12; y1: 1 }
    Rectangle { x: -3.5; y: -9; width: 7; height: 7; radius: 3.5; color: d.lamp; antialiasing: true } Glow { y: -5.5; r: 17; color: d.lamp; core: 0.7 }
    Rectangle { x: -18; y: 5; width: 36; height: 3; color: "#ffb84a" } Repeater { model: 5; Vec { required property int index; x: -16 + index * 7.6; y: 5; d: "M0 3L3 0H6L3 3Z"; a: "#2a2015" } }
    Vec { d: "M-5 16H5L2.4 24H-2.4Z"; a: "#8a9db2"; b: "#2c3a49"; y0: 16; y1: 24 }
}

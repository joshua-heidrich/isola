// The cannon of the human cannonball. Its origin is the hub; `tilt` points it up.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: c
    property real tilt: 40
    property real kick: 0                // 0..1 recoil
    property real roll: 0                // of the wheel, degrees
    property int dir: 1
    property real size: 1
    property real fuse: 0                // 1 long .. 0 burnt down
    property real time: 0
    readonly property point mouth: Qt.point(dir * size * 118 * Math.cos(tilt * Math.PI / 180), -size * 118 * Math.sin(tilt * Math.PI / 180))
    width: 0; height: 0
    transform: Scale { xScale: c.dir * c.size; yScale: c.size }
    Vec { d: "M-70 34L-8 -6L14 14L-52 40Z"; a: "#c0484a"; b: "#6a1420"; y0: -6; y1: 40 }
    Item { rotation: -c.tilt; Item { x: -16 * c.kick
        Vec { d: "M-44 0C-44 -26 -22 -30 0 -29L104 -24V24L0 29C-22 30 -44 26 -44 0Z"; a: "#5a7ae8"; b: "#1c2c86"; y0: -29; y1: 29 }
        Vec { d: "M-30 -20Q0 -24 100 -19"; line: "#80ffffff"; w: 4 }
        Repeater { model: 3; Vec { required property int index; x: 12 + index * 32; d: "M-6 -29L6 -28.4V28.4L-6 29Z"; a: M.gold; b: "#b8741a"; y0: -29; y1: 29 } } Repeater { model: 2; Vec { required property int index; x: 28 + index * 32; d: M.star(9, 0.45); a: "#ffffff" } }
        Rectangle { x: 100; y: -29; width: 15; height: 58; radius: 6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff0a8" } GradientStop { position: 0.5; color: "#f0a826" } GradientStop { position: 1; color: "#8a4a0e" } } } Rectangle { x: 110; y: -21; width: 8; height: 42; radius: 4; color: "#160a28"; antialiasing: true }
        Rectangle { x: -55; y: -8; width: 16; height: 16; radius: 8; color: M.gold; antialiasing: true }
        Vec { visible: c.fuse > 0; readonly property real l: 28 * c.fuse; d: "M-28 -24Q" + (-32 - l * 0.4) + " " + (-28 - l * 0.8) + " " + (-28 - l) + " " + (-26 - l * 0.7); line: "#f0dcb0"; w: 3 }
        Item { visible: c.fuse > 0; x: -28 - 28 * c.fuse; y: -26 - 20 * c.fuse; Glow { r: 34; color: "#ffc040"; core: 0.9 } Vec { rotation: c.time * 900; d: M.star(12, 0.3, 7); a: "#fff6c0" } Repeater { model: 6; Rectangle { required property int index; readonly property real p: (c.time * 3 + index / 6) % 1; readonly property real a: index * 1.9 + 4; x: Math.cos(a) * 26 * p; y: Math.sin(a) * 26 * p; width: 4 * (1 - p); height: width; radius: 2; color: "#ffe080" } } } } }
    Item { y: 12; rotation: c.roll
        Rectangle { x: -30; y: -30; width: 60; height: 60; radius: 30; color: "transparent"; antialiasing: true; border { width: 9; color: M.red } } Rectangle { x: -30; y: -30; width: 60; height: 60; radius: 30; color: "transparent"; antialiasing: true; border { width: 2.4; color: M.gold } }
        Repeater { model: 4; Vec { required property int index; rotation: index * 45; d: "M-24 0H24"; line: M.gold; w: 5 } } Rectangle { x: -9; y: -9; width: 18; height: 18; radius: 9; color: M.red; antialiasing: true; border { width: 3; color: M.gold } } }
}

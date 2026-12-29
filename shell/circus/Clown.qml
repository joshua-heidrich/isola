// A clown, about 100 high, standing on its origin and looking at you. `walk`
// sets the big shoes going along `step`, `left` and `right` are the arms in
// degrees (0 hanging, 180 up).
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: c
    property real step: 0
    property real walk: 0
    property real armL: 20
    property real armR: 20
    property real joy: 0.3
    property int kind: 0
    property int dir: 1
    property real size: 1
    property real tip: 0
    property point look: Qt.point(0, 0)
    property string tool: ""             // umbrella rope trumpet pin
    default property alias held: hand.data
    readonly property color coat: ["#ffc93c", "#3f8fe8", "#ff7ab8", "#4bbf6a"][kind % 4]
    readonly property color dots: ["#dd2c46", "#ffe066", "#7a3fd6", "#ff8a2b"][kind % 4]
    width: 0; height: 0
    transform: Scale { xScale: c.dir * c.size; yScale: c.size }
    Rectangle { x: -24; y: -4; width: 48; height: 8; radius: 4; color: "#40000000"; antialiasing: true }
    Item { y: -2.6 * Math.abs(Math.sin(c.step)) * c.walk; rotation: 4 * Math.sin(c.step) * c.walk
        // Legs and shoes
        Repeater { model: 2; Item { required property int index; readonly property int s: index ? 1 : -1; readonly property real k: Math.max(0, Math.sin(c.step + (index ? 0 : 3.14))) * c.walk; x: 7 * s; y: -26
            Vec { d: "M0 0L" + (3 * parent.s) + " " + (18 - 5 * parent.k); line: "#fff2d6"; w: 7 } Vec { d: "M0 0L" + (3 * parent.s) + " " + (18 - 5 * parent.k); line: M.red; w: 7; dash: [0.35, 0.7] }
            Vec { x: 3 * parent.s; y: 20 - 6 * parent.k; rotation: -16 * parent.s * parent.k; d: "M" + -5 * parent.s + " -3C" + 0 + " -6 " + 6 * parent.s + " -5 " + 10 * parent.s + " -3C" + 19 * parent.s + " -4 " + 20 * parent.s + " 6 " + 14 * parent.s + " 6H" + -6 * parent.s + "Z"; a: "#ff5a4a"; b: "#9a1024"; y0: -5; y1: 6 } } }
        // Arms
        component Arm: Item { id: arm; property int s: 1; property real a: 20; x: 14 * s; y: -57; rotation: -s * a
            Vec { d: "M-6 -4Q0 -8 6 -4L8 20H-8Z"; a: Qt.lighter(c.coat, 1.12); b: Qt.darker(c.coat, 1.3); y0: -6; y1: 20 }
            Vec { d: "M-9 18H9L8 23H-8Z"; a: "white"; b: "#c8d4ec"; y0: 18; y1: 23 }
            Rectangle { x: -5.4; y: 22; width: 10.8; height: 11; radius: 5.4; color: "white"; antialiasing: true; border { width: 0.9; color: "#b8a8b8" } } }
        Arm { s: -1; a: c.armL }
        Arm { id: ra; s: 1; a: c.armR; Item { id: hand; y: 28 } }
        // Suit
        Vec { d: "M-14 -62C-22 -50 -25 -34 -20 -24C-14 -18 -4 -19 0 -23C4 -19 14 -18 20 -24C25 -34 22 -50 14 -62Z"; a: Qt.lighter(c.coat, 1.15); b: Qt.darker(c.coat, 1.35); y0: -62; y1: -20 }
        Repeater { model: [[-11, -50, 4], [12, -44, 4.4], [-14, -32, 4], [8, -30, 3.6], [-2, -40, 0]]; Rectangle { required property var modelData; x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]; width: 2 * modelData[2]; height: width; radius: width / 2; color: c.dots; antialiasing: true } }
        Repeater { model: 2; Rectangle { required property int index; x: -3.6; y: -52 + index * 12; width: 7.2; height: 7.2; radius: 3.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ff7a6a" } GradientStop { position: 1; color: "#a81230" } } } }
        // Ruff
        Repeater { model: 9; Rectangle { required property int index; readonly property real u: (index - 4) / 4; x: u * 17 - 5; y: -67 + 3.4 * (1 - u * u) + 2 * (index % 2); width: 10; height: 10; radius: 5; antialiasing: true; color: index % 2 ? "#ffffff" : "#cfe2ff"; border { width: 0.6; color: "#8aa4d0" } } }
        Clownhead { y: -78; scale: 1.02; joy: c.joy; look: c.look; tip: c.tip; rotation: 5 * Math.sin(c.step * 0.5 + 1) * Math.max(c.walk, 0.3); hair: ["#ff7a1f", "#e0356a", "#35b04a", "#7a4fe0"][c.kind % 4] }
    }
}

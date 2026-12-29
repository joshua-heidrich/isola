// The clown, from the neck up, about 44 wide around its nose.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: c
    property real joy: 0                 // 0..1 laughs
    property point look: Qt.point(0, 0)
    property real wide: 1
    property bool hat: true
    property real tip: 0                 // lifts the hat
    property color hair: "#ff7a1f"
    width: 0; height: 0
    Repeater { model: [[-16.5, -5, 6.6], [-19, 2.5, 6.4], [-15.5, 8.5, 5], [16.5, -5, 6.6], [19, 2.5, 6.4], [15.5, 8.5, 5]]
        Rectangle { required property var modelData; x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]; width: 2 * modelData[2]; height: width; radius: modelData[2]; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(c.hair, 1.25) } GradientStop { position: 1; color: Qt.darker(c.hair, 1.35) } } } }
    Vec { d: "M-14 -3C-14 -13 -8 -16 0 -16C8 -16 14 -13 14 -3C14.6 8 9 16.5 0 16.5C-9 16.5 -14.6 8 -14 -3Z"; a: "#fff6ea"; b: "#ecc9b0"; y0: -16; y1: 17 }
    Vec { d: "M-10.6 -9L-6 -14.6L-1.6 -9L-6 1Z"; a: "#5ab7ff"; opacity: 0.75 } Vec { d: "M10.6 -9L6 -14.6L1.6 -9L6 1Z"; a: "#5ab7ff"; opacity: 0.75 }
    Rectangle { x: -13; y: 2; width: 6; height: 5; radius: 3; color: "#70ff6f8a"; antialiasing: true } Rectangle { x: 7; y: 2; width: 6; height: 5; radius: 3; color: "#70ff6f8a"; antialiasing: true }
    // Mouth: white paint, red lips, and the laugh in it
    Vec { readonly property real j: 3.5 * c.joy; d: "M-11 5.6C-8 7.4 -4 7.6 0 7.6C4 7.6 8 7.4 11 5.6C11.6 " + (12 + j) + " 6 " + (15 + j) + " 0 " + (15 + j) + "C-6 " + (15 + j) + " -11.6 " + (12 + j) + " -11 5.6Z"; a: "#ffffff" }
    Vec { readonly property real j: 4 * c.joy; d: "M-9 7C-6 8.8 6 8.8 9 7C8.6 " + (11.6 + j) + " 5 " + (13 + j) + " 0 " + (13 + j) + "C-5 " + (13 + j) + " -8.6 " + (11.6 + j) + " -9 7Z"; a: "#e2233f"; b: "#a81230"; y0: 7; y1: 15 }
    Vec { readonly property real j: 3.6 * c.joy; d: "M-6.8 8.7C-4 9.8 4 9.8 6.8 8.7C6 " + (10.4 + j) + " 3 " + (11.2 + j) + " 0 " + (11.2 + j) + "C-3 " + (11.2 + j) + " -6 " + (10.4 + j) + " -6.8 8.7Z"; a: "#4a0614" }
    Eyes { y: -5.6; gap: 12; r: 3.6; at: c.look; wide: c.wide }
    Vec { y: -2.4 * c.joy; d: "M-10 -12.4Q-6.4 -15 -3.4 -12.4M10 -12.4Q6.4 -15 3.4 -12.4"; line: "#7a3a10"; w: 1.5 }
    Rectangle { x: -4.8; y: -2.8; width: 9.6; height: 9.6; radius: 4.8; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ff6a5a" } GradientStop { position: 1; color: "#c01030" } } Rectangle { x: 2; y: 1.6; width: 2.8; height: 2; radius: 1; color: "#d0ffffff"; antialiasing: true } }
    Item { visible: c.hat; x: 3; y: -14.6 - 7 * c.tip; rotation: 13 + 12 * c.tip
        Vec { d: "M-6.4 0C-7 -9 -5 -10.6 0 -10.6C5 -10.6 7 -9 6.4 0Z"; a: "#5a48c8"; b: "#2a1f7a"; y0: -11; y1: 0 } Vec { d: "M-6.4 -3.6H6.5V0H-6.4Z"; a: M.gold }
        Rectangle { x: -10; y: -1; width: 20; height: 2.8; radius: 1.4; color: "#3c2fa0"; antialiasing: true }
        Vec { x: 5; y: -9; rotation: -20 * c.tip; d: "M0 0V-5"; line: "#46b04a"; w: 1.2 } Vec { x: 5; y: -14; d: M.star(3.4, 0.6, 6); a: "#ff8ac0" } Rectangle { x: 3.9; y: -15.1; width: 2.2; height: 2.2; radius: 1.1; color: M.gold } }
}

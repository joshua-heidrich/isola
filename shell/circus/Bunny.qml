// The rabbit, from the shoulders up; its origin is where it comes out of the hat.
import QtQuick
import "../tiles"
Item {
    id: b
    property real ear: 0                 // degrees
    property real wide: 1
    property point look: Qt.point(0, 0)
    property real chew: 0
    width: 0; height: 0
    component Ear: Item { Vec { d: "M-3.4 0C-6 -9 -4.6 -20 0 -21C4.6 -20 6 -9 3.4 0Z"; a: "#ffffff"; b: "#d9d2e2"; y0: -21; y1: 0 } Vec { d: "M-1.7 -2C-3.2 -9 -2.4 -16.6 0 -17.4C2.4 -16.6 3.2 -9 1.7 -2Z"; a: "#ffb3c6"; b: "#ff8aa8"; y0: -17; y1: -2 } }
    Ear { x: -4.4; y: -17; rotation: -11 - b.ear } Ear { x: 4.4; y: -17; rotation: 13 + 1.4 * b.ear }
    Vec { d: "M-8 0C-11 -4 -12 -8 -11 -12C-10 -18 -5 -20.4 0 -20.4C5 -20.4 10 -18 11 -12C12 -8 11 -4 8 0Z"; a: "#ffffff"; b: "#dcd5e6"; y0: -20; y1: 0 }
    Eyes { y: -12.4; gap: 10; r: 2.7; pupil: 0.62; wide: b.wide; at: b.look }
    Vec { d: "M-2 -8.6H2L0 -6.6Z"; a: "#ff7a9a" } Vec { d: "M-3.4 -5C-2.4 -4 -0.6 -4 0 -6.4C0.6 -4 2.4 -4 3.4 -5"; line: "#8a7a96"; w: 0.9 }
    Rectangle { x: -2; y: -4.6 + 0.8 * b.chew; width: 4; height: 3.4; radius: 0.8; color: "white"; antialiasing: true; border { width: 0.5; color: "#b0a6bc"; pixelAligned: false } }
    Vec { d: "M-5 -7.4L-13 -9M-5 -6.4L-13 -5.6M5 -7.4L13 -9M5 -6.4L13 -5.6"; line: "#a0b8aec8"; w: 0.6 }
}

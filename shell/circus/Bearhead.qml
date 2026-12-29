// The bear, from the neck up, about 36 wide.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: b
    property real joy: 0
    property point look: Qt.point(0.4, 0)
    property real wide: 1
    width: 0; height: 0
    Rectangle { x: -21; y: -18; width: 14; height: 14; radius: 7; color: "#8a5228"; antialiasing: true } Rectangle { x: 5; y: -19; width: 14; height: 14; radius: 7; color: "#8a5228"; antialiasing: true } Rectangle { x: -17.6; y: -14.6; width: 7.4; height: 7.4; radius: 3.7; color: "#e0a87a"; antialiasing: true } Rectangle { x: 8.4; y: -15.6; width: 7.4; height: 7.4; radius: 3.7; color: "#e0a87a"; antialiasing: true }
    Vec { d: "M-18 0C-19 -13 -10 -17 0 -17C11 -17 19 -12 18 0C17.6 10 9 16 0 16C-10 16 -17.4 10 -18 0Z"; a: "#b87644"; b: "#7e4822"; y0: -17; y1: 16 }
    Vec { d: "M-6 6C-6 -1 0 -3 5 -3C11 -3 16 0 16 6C16 12 10 14.4 5 14.4C0 14.4 -6 12 -6 6Z"; a: "#f0c898"; b: "#cf9a64"; y0: -3; y1: 14 } Vec { d: "M1.4 -0.4Q5.4 -2.6 9.6 -0.4Q8 4 5.4 4Q3 4 1.4 -0.4Z"; a: "#2a140a" } Vec { d: "M5.4 4V6.6Q1.6 " + (9.6 + 2 * b.joy) + " -1 7M5.4 6.6Q9.4 " + (9.6 + 2 * b.joy) + " 12 7"; line: "#5a2c12"; w: 1.5 }
    Eyes { x: 3; y: -6; gap: 13; r: 3.2; pupil: 0.62; at: b.look; wide: b.wide }
    Vec { d: "M-7 -15L0 -34L10 -15.6Q1 -12.6 -7 -15Z"; a: "#5ab4ff"; b: "#1f62c8"; y0: -34; y1: -14 } Vec { d: "M-4 -23L4.6 -19.6M-2 -28L3.6 -26"; line: M.gold; w: 2 } Rectangle { x: -3.4; y: -38; width: 7; height: 7; radius: 3.5; color: "#ffffff"; antialiasing: true }
}

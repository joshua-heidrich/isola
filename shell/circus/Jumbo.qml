// An elephant on parade, about 150 long, looking to the right.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: e
    property real step: 0
    property int dir: 1
    property real size: 1
    property real up: 0                  // the trunk, 0 hanging .. 1 up
    width: 0; height: 0
    transform: Scale { xScale: e.dir * e.size; yScale: e.size }
    Rectangle { x: -58; y: -5; width: 116; height: 10; radius: 5; color: "#40000000"; antialiasing: true }
    component Leg: Item { property real a; property color c; rotation: 15 * Math.sin(a); y: -40 - 2 * Math.max(0, Math.cos(a)); Vec { d: "M-10 -8H10L11 38Q11 41 8 41H-9Q-11 41 -11 38Z"; a: parent.c; b: Qt.darker(parent.c, 1.3); y0: -8; y1: 41 } Repeater { model: 3; Rectangle { required property int index; x: -8 + index * 6; y: 36; width: 4.6; height: 5; radius: 2.3; color: "#f0e8dc"; antialiasing: true } } }
    Leg { x: -30; a: e.step + 1; c: "#7280a2" } Leg { x: 30; a: e.step + 2.6; c: "#7280a2" }
    Item { y: 1.8 * Math.sin(e.step * 2)
        Vec { d: "M-52 -68Q-66 -60 " + (-60 + 5 * Math.sin(e.step)) + " -42"; line: "#6a7898"; w: 4 }
        Vec { d: "M-54 -64C-56 -92 -28 -100 0 -99C30 -98 50 -88 50 -62C50 -40 34 -30 2 -30C-34 -30 -52 -38 -54 -64Z"; a: "#c2cde6"; b: "#7886a8"; y0: -99; y1: -30 }
        Vec { d: "M-26 -98.6Q-2 -102 24 -97.6L30 -52Q0 -44 -32 -52Z"; a: M.velvet.hi; b: M.velvet.mid; y0: -100; y1: -48 } Vec { d: "M-32 -52Q0 -44 30 -52L30.6 -46Q0 -38 -32.8 -46Z"; a: M.gold; b: "#c8881e"; y0: -52; y1: -40 } Vec { x: -1; y: -72; d: M.star(13, 0.45); a: M.gold; b: M.orange; y0: -12; y1: 10 } }
    Leg { x: -38; a: e.step + 3.6; c: "#93a1c2" } Leg { x: 22; a: e.step + 5.2; c: "#93a1c2" }
    Item { x: 52; y: -78 + 2 * Math.sin(e.step * 2 + 0.6); rotation: 3 * Math.sin(e.step) - 6 * e.up
        readonly property string trunk: "M14 8C" + (30 + 6 * e.up) + " " + (10 - 8 * e.up) + " " + (34 + 14 * e.up) + " " + (34 - 34 * e.up) + " " + (30 + 14 * e.up) + " " + (52 - 72 * e.up) + "Q" + (30 + 14 * e.up) + " " + (60 - 90 * e.up) + " " + (40 + 14 * e.up) + " " + (58 - 92 * e.up)
        id: head
        Vec { d: head.trunk; line: "#66749a"; w: 15 } Vec { d: head.trunk; line: "#a4b2d2"; w: 12 }
        Vec { d: "M12 18Q28 26 36 14"; line: "#fff8e8"; w: 6 }
        Vec { d: "M-20 -4C-20 -22 -8 -28 6 -27C22 -26 28 -14 27 0C26 14 18 22 4 22C-10 22 -20 12 -20 -4Z"; a: "#c8d3ea"; b: "#8593b5"; y0: -27; y1: 22 }
        Eyes { x: 13; y: -6; gap: 12; r: 4.6; at: Qt.point(0.6, 0) } Vec { d: "M7 10Q14 16 20 11"; line: "#5a688c"; w: 2 }
        Item { x: -8; y: -8; transform: Scale { xScale: 1 - 0.22 * Math.abs(Math.sin(e.step * 1.3)) } Vec { d: "M6 -14C-12 -24 -34 -14 -32 8C-31 28 -12 34 2 20C10 10 14 -4 6 -14Z"; a: "#b4c0dc"; b: "#6f7da0"; y0: -20; y1: 28 } Vec { d: "M2 -8C-10 -14 -26 -8 -24 6C-23 20 -10 24 -1 14Z"; a: "#ffc8d4"; b: "#e08aa0"; y0: -12; y1: 22 } }
        Vec { d: "M-6 -25L4 -50L18 -23Q6 -20 -6 -25Z"; a: M.gold; b: M.orange; y0: -50; y1: -22 } Vec { d: "M-2 -35L10 -31M1 -42.6L7 -40.6"; line: M.red; w: 3 } Rectangle { x: -0.6; y: -56; width: 9; height: 9; radius: 4.5; color: "white"; antialiasing: true } }
}

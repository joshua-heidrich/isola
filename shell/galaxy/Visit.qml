// News: a saucer sets something down at the dish. Now and then it is a cow.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property point to
    ms: 3000
    readonly property bool cow: seed > 0.6
    readonly property int side: seed * 10 % 1 < 0.5 ? 1 : -1
    readonly property real come: back(span(0, 0.2))
    readonly property real go: inn(span(0.78, 1))
    readonly property real time: t * ms / 1000
    readonly property real x0: to.x + act.side * (1200 * (1 - act.come) - 1700 * act.go) + 9 * Math.sin(act.time * 4)
    readonly property real y0: to.y + 210 + 60 * (1 - act.come) - 260 * act.go + 6 * Math.sin(act.time * 6)
    readonly property real lift: both(span(0.30, 0.60))
    Saucer { x: act.x0; y: act.y0; size: 1.9; time: act.time; rotation: act.side * (-18 * (1 - act.come) - 22 * act.go); ray: -100 * act.during(0.22, 0.72, 0.05) }
    Item { visible: act.t > 0.26 && act.t < 0.64; x: act.x0; y: act.y0 - 50 - (act.y0 - 50 - act.to.y) * act.lift; rotation: 260 * act.lift * act.side; scale: 1.5 - 0.7 * act.lift; opacity: act.during(0.26, 0.64, 0.03)
        Item { visible: !act.cow; Vec { d: "M-16 -11H16V11H-16Z"; a: "#c8f4ff"; b: "#4a90b8"; y0: -11; y1: 11 } Vec { d: "M-16 -11L0 3L16 -11"; line: "#143c56"; w: 2.4 } }
        Item { visible: act.cow
            Vec { d: "M-16 -12C-6 -16 8 -14 15 -11C19 -14 26 -12 27 -6C29 -2 25 1 21 0C19 6 14 7 13 7L13 17H9L8 8H-8L-9 17H-13L-13 6C-19 2 -20 -8 -16 -12Z"; a: "#ffffff"; b: "#c9c2ba"; y0: -14; y1: 17 }
            Vec { d: "M-13 -10C-7 -13 -3 -8 -6 -3C-10 0 -15 -4 -13 -10ZM4 -8C9 -10 12 -5 9 -1C5 1 1 -4 4 -8Z"; a: "#2a221c" }
            Vec { d: "M22 -4C26 -5 29 -3 28 0C26 2 22 1 22 -4Z"; a: "#f0a8a0" } Rectangle { x: 20; y: -9; width: 2.6; height: 2.6; radius: 1.3; color: "black" }
            Vec { d: "M-17 -9C-23 -6 -20 2 -24 5"; line: "#ded8d0"; w: 2 } Vec { d: "M16 -12L14 -17M21 -13L22 -18"; line: "#d8c8a0"; w: 2.2 } } }
    Glow { x: act.to.x; y: act.to.y; r: 110; color: "#9affd8"; core: 0.85 * act.during(0.58, 0.84, 0.08) }
    Repeater { model: 3; Rectangle { required property int index; readonly property real p: act.span(0.60 + 0.04 * index, 0.80 + 0.04 * index); readonly property real d: 40 + 170 * act.out(p); visible: p > 0 && p < 1; x: act.to.x - d / 2; y: act.to.y - d / 2; width: d; height: d; radius: d / 2; antialiasing: true; color: "transparent"; border { width: 3; color: "#a8ffe0" } opacity: 1 - p } }
}

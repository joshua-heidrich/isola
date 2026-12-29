// Post: a pigeon drops a scroll at the bell.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property point to
    ms: 2600
    readonly property int side: seed < 0.5 ? 1 : -1
    readonly property real drop: 0.52
    Pigeon { readonly property real p: act.span(0, act.drop); readonly property real q: act.span(act.drop, 1)
        x: act.to.x - act.side * 900 * (1 - act.out(p)) + act.side * 1100 * act.inn(q); y: act.to.y + 96 + 300 * Math.pow(1 - p, 2) - 40 * Math.sin(p * 9) * (1 - p) - 170 * act.inn(q)
        dir: act.side; size: 1.7; laden: act.t < act.drop; flap: act.t * act.ms / 1000 * (17 - 5 * Math.sin(p * 3.14)); rotation: act.side * (-14 * p + 8 * q) }
    Item { visible: act.t > act.drop; readonly property real p: act.span(act.drop, act.drop + 0.13); x: act.to.x; y: act.to.y + 130 - 120 * act.out(p); scale: 1.7 - 0.9 * p; rotation: 360 * p; opacity: 1 - act.span(act.drop + 0.10, act.drop + 0.14)
        Rectangle { x: -12; y: -4; width: 24; height: 8; radius: 4; gradient: Gradient { GradientStop { position: 0; color: M.page.hi } GradientStop { position: 1; color: M.page.lo } } } Rectangle { x: -2.5; y: -4.5; width: 5; height: 9; color: "#a8342a" } }
    Glow { x: act.to.x; y: act.to.y; r: 90 * (0.6 + act.span(act.drop + 0.12, act.drop + 0.4)); color: M.gold.lit; core: 0.7 * act.during(act.drop + 0.11, act.drop + 0.42, 0.06) }
    Repeater { model: 5
        Vec { required property int index; readonly property real p: act.span(act.drop - 0.02, 1); visible: p > 0; x: act.to.x + (index - 2) * 30 + 26 * Math.sin(p * 9 + index); y: act.to.y + 100 + (190 + 40 * index) * p; rotation: 60 * Math.sin(p * 8 + index * 2); d: "M0 -12C6 -8 6 4 0 14C-6 4 -6 -8 0 -12Z"; a: "#f2f6fa"; b: "#a6b2bf"; y0: -12; y1: 14; opacity: 1 - act.span(0.8, 1) } }
}

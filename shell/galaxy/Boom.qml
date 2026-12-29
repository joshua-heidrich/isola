// A window blows up, as things in space do: in a ring.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property rect at
    ms: 1900
    readonly property point mid: Qt.point(at.x + at.width / 2, at.y + at.height / 2)
    readonly property real reach: Math.hypot(at.width, at.height)
    readonly property int cols: Math.max(4, Math.min(8, Math.round(at.width / 180)))
    readonly property int rows: Math.max(3, Math.min(6, Math.round(at.height / 180)))
    readonly property real hit: 0.16
    // Shards of the hull
    Repeater { model: act.cols * act.rows * 2
        Item { id: s; required property int index
            readonly property int c: (index >> 1) % act.cols
            readonly property int r: Math.floor((index >> 1) / act.cols)
            readonly property bool low: index % 2 === 1
            readonly property real w: act.at.width / act.cols
            readonly property real h: act.at.height / act.rows
            readonly property real x0: act.at.x + (c + (low ? 0.66 : 0.34)) * w
            readonly property real y0: act.at.y + (r + (low ? 0.66 : 0.34)) * h
            readonly property real dx: (x0 - act.mid.x) / act.reach
            readonly property real dy: (y0 - act.mid.y) / act.reach
            readonly property real q: act.span(act.hit + 0.10 * Math.hypot(dx, dy), 1)
            readonly property real go: act.out(q) * (0.7 + 0.9 * act.rnd(index))
            x: x0 + dx * act.reach * 1.5 * go + (act.t < act.hit ? 7 * (act.rnd(index + Math.floor(act.t * 90)) - 0.5) : 0); y: y0 + dy * act.reach * 1.5 * go
            rotation: 420 * (act.rnd(index + 11) - 0.5) * go; scale: 1 - 0.65 * q
            opacity: act.span(0, 0.04) * (1 - act.span(0.62, 1))
            Vec { d: s.low ? "M" + -0.66 * s.w + " " + 0.34 * s.h + "L" + 0.34 * s.w + " " + -0.66 * s.h + "V" + 0.34 * s.h + "Z" : "M" + -0.34 * s.w + " " + -0.34 * s.h + "H" + 0.66 * s.w + "L" + -0.34 * s.w + " " + 0.66 * s.h + "Z"
                readonly property real k: act.rnd(s.index + 5); a: Qt.hsla(0.58, 0.22, 0.42 + 0.2 * k, 1); b: Qt.hsla(0.60, 0.30, 0.15 + 0.1 * k, 1); y0: -0.34 * s.h; y1: 0.66 * s.h }
            Vec { d: s.low ? "M" + -0.66 * s.w + " " + 0.34 * s.h + "L" + 0.34 * s.w + " " + -0.66 * s.h : "M" + 0.66 * s.w + " " + -0.34 * s.h + "L" + -0.34 * s.w + " " + 0.66 * s.h
                line: act.t < act.hit ? "#ffe08a" : "#ff7a2a"; w: 2 + 3 * act.span(0, act.hit) * (1 - s.q) }
            Repeater { model: 2; Rectangle { required property int index; x: -0.2 * s.w + index * 18; y: -4; width: 9; height: 5; color: "#ffe9a0"; opacity: act.t < 0.4 ? 0.9 : 0.2 } } } }
    Repeater { model: 8; Blast { required property int index; readonly property real late: index === 0 ? act.hit : 0.05 + 0.05 * index; x: index === 0 ? act.mid.x : act.at.x + act.at.width * (0.1 + 0.8 * act.rnd(index)); y: index === 0 ? act.mid.y : act.at.y + act.at.height * (0.1 + 0.8 * act.rnd(index + 9)); r: index === 0 ? Math.min(330, act.reach * 0.3) : 80 + 90 * act.rnd(index + 20); p: act.span(late, late + 0.42) } }
    Glow { x: act.mid.x; y: act.mid.y; r: act.reach * 0.9; color: "#fff4d6"; core: act.t < act.hit ? 0.3 * act.span(0.06, act.hit) : 1 - act.span(act.hit, act.hit + 0.18) }
    Repeater { model: 2; Ring { required property int index; readonly property real p: act.span(act.hit + 0.05 * index, 0.72 + 0.12 * index); readonly property real d: act.reach * 2.1 * act.out(p); visible: p > 0 && p < 1; x: act.mid.x; y: act.mid.y; r: d / 2; flat: 0.24; rotation: -14; w: 46 * (1 - p) + 2; color: index ? "#8ac8ff" : "#ffd9a0"; opacity: 0.9 * (1 - p) } }
    // One escape pod
    Item { readonly property real p: act.span(act.hit + 0.04, 1); visible: p > 0; x: act.mid.x + 900 * p * (act.seed < 0.5 ? 1 : -1); y: act.mid.y - 700 * act.inn(p) - 60 * p; Ship { kind: 0; size: 1.3; dir: act.seed < 0.5 ? 1 : -1; time: act.t; burn: 1.6; rotation: act.seed < 0.5 ? -30 : 30 } }
}

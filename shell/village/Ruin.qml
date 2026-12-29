// A window goes: a boulder comes flying, and nothing is left but stones that
// roll away. Someone just makes it out.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 1900
    readonly property int cols: Math.max(4, Math.min(10, Math.round(at.width / 150)))
    readonly property int rows: Math.max(3, Math.min(8, Math.round(at.height / 130)))
    readonly property real hit: 0.17
    readonly property int side: seed < 0.5 ? -1 : 1
    readonly property point aim: Qt.point(at.x + at.width * (0.5 + 0.12 * side), at.y + at.height * 0.45)
    readonly property real floor: Math.min(scene.height - 4, at.y + at.height)
    readonly property real folk: Math.max(1.2, Math.min(2.2, at.height / 500))
    // The wall that stood there, until it is hit
    Repeater { model: act.rows * act.cols
        Rectangle { id: s; required property int index
            readonly property int r: Math.floor(index / act.cols)
            readonly property int c: index % act.cols
            readonly property real x0: act.at.x + c * act.at.width / act.cols
            readonly property real y0: act.at.y + r * act.at.height / act.rows
            readonly property real dx: (x0 + width / 2 - act.aim.x) / act.at.width
            readonly property real dy: (y0 + height / 2 - act.aim.y) / act.at.height
            readonly property real wait: 0.10 * Math.hypot(dx, dy)
            readonly property real q: Math.max(0, act.t - act.hit - wait) * act.ms / 1000
            readonly property real vx: dx * 1500 - act.side * 260 + 240 * (act.rnd(index) - 0.5)
            readonly property real vy: dy * 500 - 420 - 420 * act.rnd(index + 99)
            readonly property real fall: y0 + vy * q + 1500 * q * q
            readonly property bool down: fall > act.floor - 0.6 * height
            width: act.at.width / act.cols - 3; height: act.at.height / act.rows - 3; radius: 6; antialiasing: true
            x: x0 + vx * q; y: Math.min(fall, act.floor - 0.6 * height)
            scale: 1 - 0.4 * Math.min(1, 1.6 * q)
            rotation: (act.rnd(index + 7) - 0.5) * 700 * q
            opacity: act.span(0, 0.06) * (1 - act.span(0.70, 0.92))
            readonly property real k: act.rnd(index + 3)
            gradient: Gradient { GradientStop { position: 0; color: M.mix(M.stone.hi, M.stone.lit, s.k) } GradientStop { position: 0.12; color: M.mix(M.stone.lit, M.stone.mid, 0.7 * s.k) } GradientStop { position: 1; color: M.mix(M.stone.mid, M.stone.lo, s.k) } }
            border { width: 1.5; color: M.stone.deep } } }
    // The boulder, trailing smoke
    Repeater { model: 7
        Item { required property int index; readonly property real p: act.span(0.0, act.hit) - index * 0.07
            visible: act.t < act.hit + 0.04 && p > 0
            x: act.aim.x - act.side * (1 - p) * 1300; y: act.aim.y - 520 * Math.sin(Math.PI * Math.min(1, p)) * (1 - 0.2 * p) + 480 * (1 - p)
            Rectangle { visible: parent.index > 0; readonly property real d: 64 - 6 * parent.index; x: -d / 2; y: -d / 2; width: d; height: d; radius: d / 2; color: "#8c857a"; opacity: 0.5 - 0.06 * parent.index; antialiasing: true }
            Item { visible: parent.index === 0; rotation: act.t * 2600
                Vec { d: "M-30 -14C-26 -32 -6 -38 12 -32C32 -28 38 -8 32 10C28 30 8 38 -10 33C-30 30 -40 6 -30 -14Z"; a: "#cfc6b2"; b: "#5b5448"; y0: -36; y1: 36 }
                Vec { d: "M-14 -20L-4 -8L-12 6M10 14L20 2"; line: "#4a443a"; w: 2.4 } } } }
    // The blow
    Glow { x: act.aim.x; y: act.aim.y; r: 420; color: "#fff1c4"; core: 0.9 * (1 - act.span(act.hit, act.hit + 0.1)) * (act.t > act.hit ? 1 : 0) }
    Rectangle { readonly property real d: 1500 * act.out(act.span(act.hit, act.hit + 0.28)); visible: act.t > act.hit; x: act.aim.x - d / 2; y: act.aim.y - d / 2; width: d; height: d; radius: d / 2; color: "transparent"; antialiasing: true; border { width: 10 * (1 - act.span(act.hit, act.hit + 0.28)); color: "#d8f4e6c4" } opacity: 1 - act.span(act.hit, act.hit + 0.28) }
    Repeater { model: 9
        Puff { required property int index; readonly property real late: 0.03 * (index % 4)
            x: act.at.x + act.at.width * (0.06 + 0.88 * index / 8); y: index % 2 ? act.floor : act.aim.y + 90; r: 190 + 60 * act.rnd(index); p: act.span(act.hit + late, 0.66 + late); color: "#d9cbaa"; n: 9 } }
    // Runs for it
    Folk { readonly property real p: act.span(act.hit - 0.05, 0.86); x: act.aim.x + act.side * (60 + 900 * p); y: act.floor - 6; size: act.folk * 1.15; dir: act.side; kind: Math.floor(act.seed * 6); walk: 1; step: act.t * 62; joy: 0.55 + 0.3 * Math.sin(act.t * 50); opacity: act.during(act.hit - 0.05, 0.9, 0.06) }
    Sheep { readonly property real p: act.span(act.hit, 0.95); x: act.aim.x - act.side * (30 + 820 * p); y: act.floor - 4; size: act.folk * 1.1; dir: -act.side; step: act.t * 70; opacity: act.during(act.hit, 0.96, 0.06) }
}

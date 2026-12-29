// A window turns out to have been a balloon.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 3000
    readonly property real time: t * ms / 1000
    readonly property real blow: both(span(0.02, 0.22))
    readonly property real go: span(0.30, 0.94)
    readonly property color paint: [M.red, "#3f8fe8", "#ff6fae", "#46b04a"][Math.floor(seed * 4)]
    readonly property real r0: Math.min(210, Math.min(at.width, at.height) * 0.36)
    readonly property real r: r0 * (1 - 0.88 * go)
    readonly property point mid: Qt.point(at.x + at.width / 2, at.y + at.height / 2)
    // Loops over the whole screen, faster and smaller
    function path(g) { const w = g * g * 0.4 + g * 0.6, a = 1.3 + w * 21 + seed * 6; const k = Math.min(1, g * 5), s = 1 - 0.55 * g;
        return Qt.point(mid.x + (width * 0.5 + Math.cos(a) * width * 0.40 * s + Math.sin(a * 2.3) * width * 0.07 - mid.x) * k * Math.min(1, g * 2.4), mid.y + (height * 0.5 + Math.sin(a * 1.27) * height * 0.36 * s - mid.y) * k * Math.min(1, g * 2.4)); }
    readonly property point here: path(go)
    readonly property point next_: path(Math.min(1, go + 0.012))
    // The way it blows out its air
    Repeater { model: 16; Rectangle { required property int index; readonly property real g: act.go - 0.006 * (index + 1); readonly property point p: act.path(Math.max(0, g)); readonly property real d: 14 + index * 3.2; visible: g > 0 && act.go < 1; x: p.x - d / 2; y: p.y - d / 2; width: d; height: d; radius: d / 2; color: "white"; opacity: 0.6 * (1 - index / 16); antialiasing: true } }
    Item { visible: act.go < 1; x: act.here.x; y: act.here.y; opacity: act.span(0, 0.04)
        rotation: act.go > 0 ? Math.atan2(act.next_.y - act.here.y, act.next_.x - act.here.x) * 57.3 + 90 : 3 * Math.sin(act.time * 16) * act.blow
        // From a window to a ball
        Rectangle { readonly property real k: act.blow; width: act.at.width * (1 - k) + 2 * act.r * k; height: act.at.height * (1 - k) + 2.24 * act.r * k; x: -width / 2; y: -height / 2; radius: 20 + (Math.min(width, height) / 2 - 20) * k; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(act.paint, 1.35) } GradientStop { position: 0.6; color: act.paint } GradientStop { position: 1; color: Qt.darker(act.paint, 1.6) } } border { width: 2; color: Qt.darker(act.paint, 1.7) } }
        Item { scale: act.r / 100; opacity: act.span(0.10, 0.22)
            Vec { d: "M-58 -52Q-44 -86 -10 -92"; line: "#c0ffffff"; w: 13 } Vec { d: "M-12 108L0 100L12 108L16 122H-16Z"; a: Qt.darker(act.paint, 1.5) } Vec { visible: act.go > 0; y: 120; d: "M-9 0L" + -14 + " " + (26 + 8 * Math.sin(act.time * 60)) + "L0 16L14 " + (26 + 8 * Math.cos(act.time * 60)) + "L9 0Z"; a: "#c0ffffff" }
            Eyes { y: -14; gap: 56; r: 19 + 5 * (act.go > 0 ? 1 : 0); pupil: act.go > 0 ? 0.24 : 0.46; at: Qt.point(Math.sin(act.time * 20) * 0.6, act.go > 0 ? -0.6 : 0) }
            Vec { d: act.go > 0 ? "M-20 40C-20 22 20 22 20 40C20 66 -20 66 -20 40Z" : "M-18 38Q0 52 18 38"; a: "#4a0614"; line: act.go > 0 ? "transparent" : "#4a0614"; w: act.go > 0 ? 0 : 6 }
            Rectangle { x: -74; y: 14; width: 32; height: 22; radius: 11; color: "#60ff9ab0"; antialiasing: true } Rectangle { x: 42; y: 14; width: 32; height: 22; radius: 11; color: "#60ff9ab0"; antialiasing: true } } }
    // The one with the pin
    Clown { x: act.mid.x + act.r0 + 130 + 400 * (1 - act.out(act.span(0.06, 0.24))); y: Math.min(act.height - 14, act.mid.y + act.r0 + 60); dir: -1; size: 1.7; kind: 3; step: act.time * 14; walk: act.t < 0.24 ? 1 : 0; armR: 20; armL: act.t > 0.36 ? 150 : 30 + 62 * act.span(0.24, 0.29); joy: act.t > 0.30 ? 1 : 0; tip: act.t > 0.30 ? 1 - act.span(0.3, 0.5) : 0; opacity: 1 - act.span(0.62, 0.72); look: act.go > 0 ? Qt.point(-Math.cos(act.time * 9), -0.5) : Qt.point(-0.8, 0) }
    Item { visible: act.t > 0.29 && act.t < 0.38; x: act.mid.x + act.r0; y: act.mid.y; readonly property real q: act.span(0.29, 0.38); Vec { rotation: 10; scale: 1 + 3 * parent.q; d: M.star(24, 0.4, 9); a: "white"; opacity: 1 - parent.q } Text { x: 20; y: -120 - 40 * parent.q; rotation: 12; text: "PFFFT"; color: "white"; style: Text.Outline; styleColor: M.velvet.lo; opacity: 1 - act.inn(parent.q); font { family: "Rye"; pixelSize: 64 } } }
    // What is left
    Item { readonly property point e: act.path(1); readonly property real q: act.span(0.94, 1); visible: q > 0; x: e.x; y: e.y; Vec { scale: 0.5 + 2 * parent.q; d: M.star(24, 0.5, 8); a: act.paint; opacity: 1 - parent.q } }
}

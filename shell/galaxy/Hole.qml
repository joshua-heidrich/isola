// A window falls into a black hole.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property rect at
    ms: 1900
    readonly property point mid: Qt.point(at.x + at.width / 2, at.y + at.height / 2)
    readonly property int cols: Math.max(6, Math.min(12, Math.round(at.width / 120)))
    readonly property int rows: Math.max(4, Math.min(9, Math.round(at.height / 120)))
    readonly property real r: Math.min(130, at.height * 0.17) * back(span(0.02, 0.2)) * (1 - inn(span(0.78, 0.88)))
    readonly property real time: t * ms / 1000
    // The disc of what it eats, half behind it, half in front
    component Halo: Item { id: halo; property bool front; x: act.mid.x; y: act.mid.y; rotation: -16
        Item { clip: true; x: -act.r * 5; width: act.r * 10; y: halo.front ? 0 : -act.r * 2.4; height: act.r * 2.4
            Repeater { model: 16; Ring { required property int index; x: act.r * 5; y: halo.front ? 0 : act.r * 2.4; r: act.r * (1.45 + index * 0.17); flat: 0.22 + 0.01 * Math.sin(index * 2 + act.time * 4); w: act.r * (0.10 + 0.07 * Math.abs(Math.sin(index * 3.3)))
                color: Qt.hsla(0.13 - 0.0075 * index, 1, 0.86 - 0.035 * index, (0.95 - 0.055 * index) * (0.65 + 0.35 * Math.sin(index * 5.1 + act.time * 9))) } } } }
    Glow { x: act.mid.x; y: act.mid.y; r: act.r * 5; color: "#ff8a3a"; core: 0.55 }
    Repeater { model: act.cols * act.rows
        Rectangle { id: s; required property int index
            readonly property real w0: act.at.width / act.cols
            readonly property real h0: act.at.height / act.rows
            readonly property real dx: act.at.x + (index % act.cols + 0.5) * w0 - act.mid.x
            readonly property real dy: act.at.y + (Math.floor(index / act.cols) + 0.5) * h0 - act.mid.y
            readonly property real far: Math.hypot(dx, dy)
            readonly property real k: far / Math.hypot(act.at.width / 2, act.at.height / 2)
            readonly property real q: act.span(0.10 + 0.24 * k, 0.46 + 0.34 * k)
            readonly property real d: far * (1 - Math.pow(q, 1.7))
            readonly property real a: Math.atan2(dy, dx) + 4.6 * q * q
            width: w0 * (1 - 0.8 * q) - 1; height: h0 * (1 - 0.93 * q) - 1; radius: 3; antialiasing: true
            x: act.mid.x + Math.cos(a) * d - width / 2; y: act.mid.y + Math.sin(a) * d * (1 - 0.35 * q) - height / 2; rotation: a * 57.3 * q
            opacity: act.span(0, 0.05) * (q < 1 ? 1 : 0)
            readonly property color c: Qt.hsla(0.59, 0.3, 0.2 + 0.16 * act.rnd(index), 1)
            gradient: Gradient { GradientStop { position: 0; color: Qt.tint(s.c, Qt.rgba(1, 0.75, 0.4, 0.75 * s.q)) } GradientStop { position: 1; color: Qt.tint(Qt.darker(s.c, 1.5), Qt.rgba(1, 0.4, 0.15, 0.8 * s.q)) } }
            border { width: 1; color: Qt.rgba(0.6, 0.85, 1, 0.35) } } }
    Halo { front: false; opacity: act.span(0.04, 0.16) }
    Rectangle { x: act.mid.x - act.r; y: act.mid.y - act.r; width: 2 * act.r; height: width; radius: act.r; color: "black"; antialiasing: true; border { width: 3; color: "#ffe3b0" } }
    Rectangle { readonly property real d: 2.5 * act.r; x: act.mid.x - d / 2; y: act.mid.y - d / 2; width: d; height: d; radius: d / 2; color: "transparent"; antialiasing: true; border { width: act.r * 0.07; color: "#a0ffcf90" } }
    Halo { front: true; opacity: act.span(0.04, 0.16) }
    // Gone: a last spark
    Glow { x: act.mid.x; y: act.mid.y; r: 460 * act.out(act.span(0.86, 0.95)); color: "#dff1ff"; core: 1 - act.span(0.87, 1) }
    Repeater { model: 2; Rectangle { required property int index; readonly property real p: act.span(0.87, 1); readonly property real w: (index ? 180 : 1100) * act.out(p); visible: p > 0; x: act.mid.x - w / 2; y: act.mid.y - 2; width: w; height: 4 * (1 - p); radius: 2; color: "white"; rotation: index * 90; opacity: 1 - p } }
}

// A window drops out of hyperspace.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property rect at
    ms: 1500
    readonly property real hit: 0.42
    readonly property point mid: Qt.point(at.x + at.width / 2, at.y + at.height / 2)
    readonly property real reach: Math.hypot(at.width, at.height)
    Wall { visible: act.t < act.hit + 0.02; scene: act.scene; x: act.at.x; y: act.at.y; width: act.at.width; height: act.at.height }
    // Space tears open
    Glow { x: act.mid.x; y: act.mid.y; r: act.reach * 0.62 * act.out(act.span(0, act.hit)); color: "#3a7cff"; core: 0.75 * act.during(0, act.hit + 0.24, 0.1) }
    Repeater { model: 80
        Item { id: s; required property int index; x: act.mid.x; y: act.mid.y; rotation: index * 137.5
            readonly property real late: act.rnd(index) * 0.5
            readonly property real p: Math.max(0, Math.min(1, act.span(0, act.hit + 0.02) * 1.5 - late))
            readonly property real q: act.span(act.hit, act.hit + 0.3)
            Rectangle { visible: s.p > 0 && s.q < 1; readonly property real far: act.reach * (0.25 + 0.6 * act.rnd(s.index + 90)); width: 30 + far * 0.7 * act.inn(s.p) * (1 - s.q); height: 1.5 + 2.4 * act.rnd(s.index + 50); radius: height / 2; x: far * (1 - act.inn(s.p)) + 26 + far * 0.7 * act.out(s.q); y: -height / 2; antialiasing: true
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#f4fbff" } GradientStop { position: 1; color: s.index % 3 ? "#006fb4ff" : "#00b48aff" } } opacity: Math.min(1, 4 * s.p) * (1 - s.q) } } }
    // The hull, stretched, snapping into its size
    Repeater { model: 5
        Rectangle { required property int index; readonly property real p: act.span(act.hit - 0.12 + index * 0.012, act.hit + 0.05 + index * 0.03); readonly property real k: act.back(p)
            visible: p > 0; opacity: (0.7 - 0.13 * index) * (1 - act.span(act.hit + 0.06, act.hit + 0.3 + 0.04 * index))
            width: Math.max(4, act.at.width * (0.02 + 0.98 * k) * (1 + 0.03 * index)); height: Math.max(3, act.at.height * (p < 0.4 ? 0.02 : 0.02 + 0.98 * act.back((p - 0.4) / 0.6)) * (1 + 0.04 * index)); x: act.mid.x - width / 2; y: act.mid.y - height / 2; radius: 20
            color: index ? "transparent" : "#eaf6ff"; border { width: 5; color: ["#ffffff", "#bfe4ff", "#7fc0ff", "#6f8cff", "#a06fff"][index] } antialiasing: true } }
    // Shock waves
    Repeater { model: 3; Ring { required property int index; readonly property real p: act.span(act.hit + 0.05 * index, act.hit + 0.42 + 0.05 * index); readonly property real d: act.reach * (0.5 + 1.5 * act.out(p)); visible: p > 0 && p < 1; x: act.mid.x; y: act.mid.y; r: d / 2; flat: 0.5; w: 16 * (1 - p) + 1; color: ["#ffffff", "#8fd0ff", "#a08aff"][index]; opacity: 0.8 * (1 - p) } }
    Repeater { model: 26; Rectangle { required property int index; readonly property real p: act.span(act.hit, 0.98); readonly property real a: index * 2.399; readonly property real go: act.out(p); visible: p > 0; x: act.mid.x + Math.cos(a) * act.at.width * (0.5 + 0.32 * go * act.rnd(index)); y: act.mid.y + Math.sin(a) * act.at.height * (0.5 + 0.34 * go * act.rnd(index + 30)); width: 5 * (1 - p) + 1; height: width; radius: width / 2; color: index % 3 ? "#cfeaff" : "#ffd98a"; opacity: 1 - p } }
}

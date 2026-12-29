// To another workspace, faster than light.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property int way: 1
    ms: 1150
    readonly property point mid: Qt.point(width * (0.5 + 0.24 * way), height * 0.46)
    readonly property real k: during(0, 1, 0.3)
    Repeater { model: 130
        Item { id: s; required property int index; x: act.mid.x; y: act.mid.y; rotation: index * 137.508
            readonly property real p: (act.t * (1.5 + 1.2 * act.rnd(index)) + act.rnd(index + 300)) % 1
            Rectangle { x: act.width * (0.06 + 1.05 * s.p * s.p); width: 14 + 620 * s.p * s.p * act.k; height: 1 + 5 * s.p; radius: height / 2; antialiasing: true; opacity: act.k * Math.min(1, 5 * s.p)
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#0090c8ff" } GradientStop { position: 1; color: ["#ffffff", "#a8dcff", "#8ab0ff", "#d0b0ff"][s.index % 4] } } } } }
    Glow { x: act.mid.x; y: act.mid.y; r: 520; color: "#9fd4ff"; core: 0.7 * act.k }
    Repeater { model: 4
        Ship { required property int index; readonly property real p: act.span(0.05 + 0.06 * index, 0.72 + 0.06 * index); x: (act.way > 0 ? 0 : act.width) + act.way * (-300 + (act.width + 700) * act.both(p)); y: act.height * [0.66, 0.38, 0.80, 0.24][index] - 80 * Math.sin(3 * p); kind: index === 0 ? 1 : 0; dir: act.way; size: [2.6, 1.9, 2.1, 1.4][index]; burn: 2.4; time: act.t; stripe: ["#4aa8f0", "#ff8a4a", "#6fdc8c", "#c08aff"][index]; rotation: act.way * -4 } }
}

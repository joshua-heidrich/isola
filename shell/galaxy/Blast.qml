// A ball of fire that turns to smoke, `p` from 0 to 1.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: b
    property real p: 0
    property real r: 100
    width: 0; height: 0
    visible: p > 0 && p < 1
    readonly property real go: 1 - Math.pow(1 - p, 3)
    Glow { r: b.r * 2.6; color: "#ffa040"; core: 0.9 * (1 - b.p) }
    Repeater { model: 24
        Rectangle { id: q; required property int index
            // From the rim inwards, the hot heart last
            readonly property real k: Math.sqrt(1 - index / 24)
            readonly property real a: index * 2.399 + b.r
            readonly property real late: Math.max(0, Math.min(1, b.p * 1.5 - 0.5 * (1 - k)))
            readonly property real d: b.r * (0.62 + 0.34 * Math.abs(Math.sin(index * 7.7))) * (0.35 + 0.75 * b.go) * (1 - 0.5 * late)
            readonly property color hot: late < 0.35 ? M.mix("#fffbe6", M.mix("#ffd65a", "#ff8a2a", k), late / 0.35) : M.mix(M.mix("#ffd65a", "#ff8a2a", k), "#4b3d3a", (late - 0.35) / 0.65)
            x: Math.cos(a) * b.r * k * b.go - d / 2; y: Math.sin(a) * b.r * k * b.go - d / 2 - 0.5 * b.r * b.p * b.p; width: d; height: d; radius: d / 2; antialiasing: true
            opacity: Math.min(1, 2.6 * (1 - b.p)) * 0.9
            gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(q.hot, 1.12) } GradientStop { position: 1; color: M.mix(q.hot, "#c8431a", 0.55 * (1 - q.late)) } } } }
}

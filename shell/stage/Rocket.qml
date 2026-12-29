// A firework: climbs, bursts into `n` sparks, falls. `p` from 0 to 1.
import QtQuick
import "../tiles"
Item {
    id: f
    property real p: 0
    property real r: 170
    property real climb: 500
    property color color: "#ffd46a"
    property color other: "white"
    property int n: 26
    width: 0; height: 0
    visible: p > 0 && p < 1
    readonly property real up: Math.min(1, p / 0.32)
    readonly property real q: Math.max(0, (p - 0.32) / 0.68)
    readonly property real go: 1 - Math.pow(1 - q, 3)
    Rectangle { visible: f.q === 0; x: -1.5; width: 3; height: 60 * (1 - f.up) + 8; y: f.climb * Math.pow(1 - f.up, 2); radius: 1.5; gradient: Gradient { GradientStop { position: 0; color: "#fff6d8" } GradientStop { position: 1; color: "#00ffb050" } } }
    Glow { visible: f.q > 0; r: f.r * (0.7 + 0.5 * f.go); color: f.color; core: 0.75 * Math.pow(1 - f.q, 3) }
    Repeater { model: f.n
        Item { id: s; required property int index
            readonly property bool inner: index % 3 === 0
            rotation: index * 360 / f.n * (inner ? 3.1 : 1)
            Rectangle { visible: f.q > 0; antialiasing: true; radius: height / 2
                x: f.r * (s.inner ? 0.55 : 1) * f.go * (1 - 0.25 * f.q) - width; width: Math.max(4, 46 * (1 - f.go)); height: 3.6
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.rgba(f.color.r, f.color.g, f.color.b, 0) } GradientStop { position: 1; color: s.inner ? f.other : f.color } }
                opacity: Math.min(1, 2.2 * (1 - f.q)) * (f.q > 0.5 ? 0.6 + 0.4 * Math.sin(40 * f.q + s.index * 2) : 1) } } }
    transform: Translate { y: 70 * f.q * f.q }
}

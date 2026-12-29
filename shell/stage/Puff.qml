// A cloud of dust that swells and is gone, `p` from 0 to 1.
import QtQuick
Item {
    id: puff
    property real p: 0
    property real r: 60
    property color color: "#d9c9a4"
    property color shade: Qt.darker(color, 1.4)
    property int n: 11
    property real wide: 1.6
    width: 0; height: 0
    visible: p > 0 && p < 1
    Repeater { model: puff.n
        Rectangle { required property int index
            readonly property real a: index * 2.4 + 0.6
            readonly property real k: 0.38 + 0.62 * Math.abs(Math.sin(index * 7.3 + puff.r))
            readonly property real go: 1 - Math.pow(1 - puff.p, 2.6)
            readonly property real d: puff.r * k * (0.35 + 0.65 * go) * (1 - Math.max(0, puff.p - 0.55) * 1.6)
            width: d; height: d; radius: d / 2; antialiasing: true
            x: Math.cos(a) * puff.r * puff.wide * 0.6 * go * k - d / 2; y: -Math.abs(Math.sin(a)) * puff.r * 0.55 * go - d / 2 - 0.2 * puff.r * puff.p
            opacity: Math.min(1, 2.6 * (1 - puff.p)) * 0.8
            gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(puff.color, 1.12) } GradientStop { position: 1; color: puff.shade } } } }
}

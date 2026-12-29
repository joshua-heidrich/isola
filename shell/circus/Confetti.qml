// A burst of paper out of a point, `p` 0..1.
import QtQuick
import "../stage"
import "Mat.js" as M
Item {
    id: c
    property real p: 0
    property int n: 60
    property real reach: 500
    property real drop: 500
    property real from: -170             // the fan, degrees
    property real to: -10
    property real salt: 0
    visible: p > 0 && p < 1
    readonly property real go: 1 - Math.pow(1 - p, 3.4)
    Repeater { model: c.visible ? c.n : 0
        Rectangle { required property int index; readonly property real a: (c.from + (c.to - c.from) * M.rnd(index + c.salt)) * Math.PI / 180; readonly property real far: c.reach * (0.25 + 0.75 * M.rnd(index + 90 + c.salt))
            x: Math.cos(a) * far * c.go + 16 * Math.sin(c.p * 22 + index); y: Math.sin(a) * far * c.go + c.drop * c.p * c.p * (0.6 + 0.6 * M.rnd(index + 40)); width: index % 3 ? 7 : 11; height: index % 3 ? 13 : 6
            rotation: 900 * c.p * (M.rnd(index + 7) - 0.3); transform: Scale { origin.y: 6; yScale: Math.cos(c.p * 26 + index) } radius: index % 5 ? 1 : 6; antialiasing: true; color: M.paints[index % 8]; opacity: Math.min(1, 4 * (1 - c.p)) } }
}

// What stands in for a window while it is part of an act: a poster of itself.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: p
    property color paint: M.red
    property string face: ""             // a clown on it
    property real time: 0
    Rectangle { anchors.fill: parent; radius: 18; antialiasing: true; color: M.brass.mid; border { width: 2; color: M.brass.deep } }
    Item { anchors.fill: parent; anchors.margins: 9; clip: true
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(p.paint, 1.12) } GradientStop { position: 1; color: Qt.darker(p.paint, 1.45) } } }
        Vec { x: parent.width / 2; y: parent.height * 0.55; rotation: p.time * 30; d: M.rays(13, Math.max(20, Math.hypot(parent.width, parent.height))); a: "#30ffffff" }
        Clownhead { x: parent.width / 2; y: parent.height / 2; scale: Math.max(0.2, Math.min(parent.width, parent.height) / 62); joy: 1; look: Qt.point(Math.cos(p.time * 6), Math.sin(p.time * 6)) } }
    Bulbs { anchors.fill: parent; r: 18; inset: 5; size: 5; gap: 22; run: Math.floor(p.time * 12) / 2 % 1 }
}

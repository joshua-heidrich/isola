// The song. A sausage dog walks along below it and gets as long as it has
// been playing.
import QtQuick
import "../tiles"
import "Mat.js" as M
SongTile {
    id: tile
    skyTop: "#8a3ac0"; skyBottom: "#3a1470"
    rows: [4, 21]
    property real step: 0
    Timer { interval: 130; repeat: true; running: tile.playing && tile.open && tile.visible; onTriggered: tile.step += 0.9 }
    Item { visible: tile.open; opacity: tile.width > 150 ? 1 : 0; y: 48.4
        readonly property real x0: 80
        readonly property real x1: x0 + 16 + Math.max(0, tile.width - 128) * tile.progress
        id: dog
        component Leg: Vec { property real a; rotation: 26 * Math.sin(a); d: "M0 0V4.4L1.8 4.8"; line: "#7a3a14"; w: 2.2 }
        Leg { x: dog.x0 + 2; y: -5; a: tile.step } Leg { x: dog.x1 - 3; y: -5; a: tile.step + 1.6 }
        Vec { x: dog.x0; y: -8; rotation: 14 * Math.sin(tile.step * 2); d: "M0 0Q-5 -1 -6 -5"; line: "#a8541e"; w: 2 }
        Rectangle { x: dog.x0 - 2; y: -10.4; width: dog.x1 - dog.x0 + 5; height: 7; radius: 3.5; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#d9803a" } GradientStop { position: 1; color: "#8a4418" } } Behavior on width { NumberAnimation { duration: 400 } } }
        Leg { x: dog.x0 + 5; y: -5; a: tile.step + 3.14 } Leg { x: dog.x1; y: -5; a: tile.step + 4.7 }
        Rectangle { x: dog.x1 - 3; y: -10.6; width: 3; height: 7.2; radius: 1; color: M.red }
        Item { x: dog.x1 + 3; y: -11 + 0.7 * Math.sin(tile.step * 2)
            Vec { d: "M-4 -3C-3 -6 2 -6 4 -3.4C7 -3.4 10.4 -2.4 10.4 -0.6C10.4 1.4 6 2.4 2 2.4C-2 2.4 -4.6 0 -4 -3Z"; a: "#e08a40"; b: "#a8541e"; y0: -6; y1: 3 } Rectangle { x: 8.8; y: -3; width: 3; height: 2.6; radius: 1.3; color: "#20100a" } Rectangle { x: 2; y: -4; width: 1.8; height: 2; radius: 0.9; color: "#20100a" }
            Vec { d: "M-2 -5C-5 -5 -5.6 1 -4.4 3.4C-2 4 -0.6 0 -0.6 -3Z"; a: "#7a3a14" } } }
}

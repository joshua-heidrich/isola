// The passwords. He has seen nothing, he says nothing.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    width: 60; paint: "#2e9e5b"; by: 28
    readonly property real gasp: live
    Layer { depth: 0.4
        Item { x: 30; y: 25 - 5 * tile.gasp; transformOrigin: Item.TopLeft
            Vec { d: "M-10.4 2V-8A10.4 10.4 0 0 1 10.4 -8V2"; line: "#5a6478"; w: 6.4 } Vec { d: "M-10.4 2V-8A10.4 10.4 0 0 1 10.4 -8V2"; line: "#dfe6f0"; w: 4 } Vec { d: "M-11.4 1V-8A11.4 11.4 0 0 1 0 -19.4"; line: "#ffffff"; w: 1 } } }
    Layer { depth: 0.6
        Item { x: 30; y: 34; rotation: 2.6 * Math.sin(tile.time * 22) * tile.live
            Vec { d: "M-17 -13H17Q20 -13 20 -10V9Q20 15 14 15H-14Q-20 15 -20 9V-10Q-20 -13 -17 -13Z"; a: "#ffdd70"; b: "#c27a1a"; y0: -13; y1: 15 } Vec { d: "M-17 -13H17Q20 -13 20 -10V9Q20 15 14 15H-14Q-20 15 -20 9V-10Q-20 -13 -17 -13Z"; line: "#7a4410"; w: 1 }
            Vec { d: "M-17 -11.4H17"; line: "#a0ffffff"; w: 1.4 } Repeater { model: 4; Rectangle { required property int index; x: index % 2 ? 15 : -17.4; y: index > 1 ? 9.6 : -9.4; width: 2.4; height: 2.4; radius: 1.2; color: "#8a5212"; antialiasing: true } }
            Eyes { y: -4.6; gap: 13; r: 4.2 + 0.7 * tile.gasp; at: tile.hovered ? Qt.point(tile.px, tile.py) : Qt.point(-0.9, 0.1); pupil: 0.5 - 0.12 * tile.gasp }
            Vec { d: "M-11 " + (-11 - 1.6 * tile.gasp) + "Q-6.6 " + (-13.6 - 2 * tile.gasp) + " -3 " + (-10.4 - tile.gasp) + "M11 " + (-11 - 1.6 * tile.gasp) + "Q6.6 " + (-13.6 - 2 * tile.gasp) + " 3 " + (-10.4 - tile.gasp); line: "#5a2f0a"; w: 2 }
            // A keyhole for a mouth, under the moustache
            Rectangle { x: -3.2 - tile.gasp; y: 4.4; width: 6.4 + 2 * tile.gasp; height: 6 + 3 * tile.gasp; radius: 4; color: "#3a1a06"; antialiasing: true }
            Vec { y: 1.6 * Math.sin(tile.time * 13) * tile.live; d: "M0 1.6C-3 -0.4 -7 0.4 -9 3.4C-10.4 5.4 -13 5.6 -15 3.6C-14.6 8.4 -9.6 9.6 -6 8.4C-3 7.4 -1 6.4 0 4.8C1 6.4 3 7.4 6 8.4C9.6 9.6 14.6 8.4 15 3.6C13 5.6 10.4 5.4 9 3.4C7 0.4 3 -0.4 0 1.6Z"; a: "#5a2f12"; b: "#2a1204"; y0: 0; y1: 9 } } }
}

// A chip on its board: the traces run to the edge of the tile, the load is
// printed on the die. Awake, signals travel along the traces - the busier,
// the faster.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property int load: 0
    width: 74
    readonly property string west: "M22 17H13L6 10H-4M22 26H-4M22 35H13L6 42H-4M29 10V5L24 0V-4M29 42V47L24 52V56"
    readonly property string east: "M52 17H61L68 10H78M52 26H78M52 35H61L68 42H78M45 10V5L50 0V-4M45 42V47L50 52V56M37 10V-4M37 42V56"
    Layer {
        depth: -1
        Vec { d: tile.west + tile.east; line: tile.t.lo; w: 2 }
        Vec { id: pulse; d: tile.west + tile.east; line: Tones.alpha(tile.t.glow, tile.live); w: 2; dash: [2.5, 9]
            NumberAnimation on dashAt { running: tile.live > 0.01; from: 0; to: -11.5; duration: 1300 - 9 * tile.load; loops: Animation.Infinite } }
        Repeater { model: [[13, 17], [61, 17], [13, 35], [61, 35]]
            Rectangle { required property var modelData; x: modelData[0] - 2.5; y: modelData[1] - 2.5; width: 5; height: 5; radius: 2.5; color: tile.t.mid } }
    }
    Layer {
        depth: 0.5
        // Pins
        Repeater { model: 12
            Rectangle { required property int index
                readonly property int s: Math.floor(index / 3); readonly property int k: index % 3
                x: s === 0 ? 18 : s === 1 ? 52 : 26.5 + k * 8; y: s < 2 ? 14.5 + k * 9 : s === 2 ? 5.5 : 42
                width: s < 2 ? 4 : 5; height: s < 2 ? 5 : 4; radius: 1; color: tile.t.hi } }
        Vec { d: "M27 8.5H47a5.5 5.5 0 0 1 5.5 5.5V38a5.5 5.5 0 0 1 -5.5 5.5H27a5.5 5.5 0 0 1 -5.5 -5.5V14a5.5 5.5 0 0 1 5.5 -5.5Z"; a: tile.t.mid; b: tile.t.lo; y0: 8; y1: 44 }
        Vec { d: "M27 8.5H47a5.5 5.5 0 0 1 5.5 5.5V15a5.5 5.5 0 0 0 -5.5 -5.5H27a5.5 5.5 0 0 0 -5.5 5.5V14a5.5 5.5 0 0 1 5.5 -5.5Z"; a: tile.t.hi }
        // The die, sunk in; it warms up from the middle
        Rectangle { x: 24.5; y: 11.5; width: 25; height: 29; radius: 3.5; gradient: Gradient { GradientStop { position: 0; color: tile.t.deep } GradientStop { position: 1; color: tile.t.bottom } } }
    }
    Layer { depth: 1; Num { x: 37; y: 26; text: tile.load; color: tile.t.ink; size: 19 } }
}

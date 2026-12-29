// A memory module across the tile. Its chips are lit as far as the memory is
// in use; awake, a read runs along them.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property int load: 0
    width: 88
    property real scan: -1
    NumberAnimation on scan { running: tile.live > 0.01; from: -1; to: 8; duration: 1500; loops: Animation.Infinite; onStopped: tile.scan = -1 }
    Layer {
        depth: 0.4
        // Contacts, with the notch
        Repeater { model: 17
            Rectangle { required property int index; visible: index !== 6; x: 3 + index * 5; y: 40; width: 3.4; height: 8; radius: 1
                gradient: Gradient { GradientStop { position: 0; color: tile.t.glow } GradientStop { position: 1; color: tile.t.hi } } } }
        Vec { d: "M0 9H88V19a3.5 3.5 0 0 0 0 7V42H37.5a2.2 2.2 0 0 0 -4.4 0H0V26a3.5 3.5 0 0 0 0 -7Z"; a: tile.t.mid; b: tile.t.lo; y0: 9; y1: 42 }
        Rectangle { x: 0; y: 9; width: 88; height: 1.2; color: tile.t.hi }
    }
    Layer {
        depth: 0.9
        Repeater { model: 7
            Rectangle {
                id: chip
                required property int index
                readonly property real lit: Math.max(0, Math.min(1, tile.load / 100 * 7 - index))
                readonly property real wave: Math.max(0, 1 - Math.abs(tile.scan - index)) * tile.live
                x: 6 + index * 11; y: 12.5; width: 9; height: 8.5; radius: 2
                color: tile.t.deep
                Rectangle { anchors.fill: parent; radius: 2; color: tile.t.glow; opacity: Math.min(1, chip.lit * 0.95 + chip.wave * 0.55); Behavior on opacity { NumberAnimation { duration: 180 } } }
                Rectangle { x: 1.5; y: 1; width: 6; height: 1; radius: 0.5; color: "white"; opacity: 0.35 * chip.lit }
            } }
    }
    Layer { depth: 1.2; Num { x: 44; y: 31.5; text: tile.load; color: tile.t.ink; size: 18 } }
}

// The fan of a graphics card. It turns as fast as the card is busy, and spins
// up under the pointer.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property int load: 0
    width: 92
    Spin { id: spin; speed: tile.hovered ? 420 + 6 * tile.load : 0 }
    Layer {
        depth: -0.6
        // Shroud: ribs behind the number
        Repeater { model: 5
            Rectangle { required property int index; x: -8 + index * 9; y: -10; width: 3; height: 74; rotation: 24; color: tile.t.lo; opacity: 0.45 } }
    }
    Layer {
        depth: 0.4
        Rectangle { x: 41; y: 1; width: 50; height: 50; radius: 25; gradient: Gradient { GradientStop { position: 0; color: tile.t.hi } GradientStop { position: 1; color: tile.t.lo } } }
        Rectangle { x: 43.5; y: 3.5; width: 45; height: 45; radius: 22.5; gradient: Gradient { GradientStop { position: 0; color: tile.t.deep } GradientStop { position: 1; color: tile.t.bottom } } }
        Item {
            x: 66; y: 26
            rotation: spin.angle
            Repeater { model: 9
                Vec { required property int index; rotation: index * 40
                    d: "M-3 -5C-6 -11 -4 -18 2.5 -20.6C6.5 -20.8 9.5 -19 10.8 -17.4C4.5 -15.5 1.5 -10.5 3.6 -5Z"; a: index % 2 ? tile.t.mid : tile.t.hi; b: tile.t.lo; y0: -21; y1: -4; opacity: 0.95 } }
        }
        // Blur of the blades at speed
        Rectangle { x: 46; y: 6; width: 40; height: 40; radius: 20; color: tile.t.mid; opacity: Math.min(0.42, Math.abs(spin.now) / 1500) }
        Rectangle { x: 59; y: 19; width: 14; height: 14; radius: 7; gradient: Gradient { GradientStop { position: 0; color: tile.t.glow } GradientStop { position: 1; color: tile.t.mid } } }
        Rectangle { x: 63.5; y: 23.5; width: 5; height: 5; radius: 2.5; color: tile.t.lo }
        Vec { d: "M48.5 13A21 21 0 0 1 62 4.6"; line: Qt.rgba(1, 1, 1, 0.35); w: 1.4 }
    }
    Layer { depth: 1; Num { x: 22; y: 26; text: tile.load; color: tile.t.ink } }
}

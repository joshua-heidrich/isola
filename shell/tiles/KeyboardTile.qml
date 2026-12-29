// Keycaps, close up. Awake a wave of keystrokes runs through them.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    width: 60
    property real wave: -2
    NumberAnimation on wave { running: tile.live > 0.01; from: -2; to: 9; duration: 1500; loops: Animation.Infinite; onStopped: tile.wave = -2 }
    Layer {
        depth: 0.5
        rotation: -8
        Repeater {
            model: 20
            Item {
                id: key
                required property int index
                readonly property int row: Math.floor(index / 5)
                readonly property int col: index % 5
                readonly property bool main: row === 1 && col === 2
                readonly property real hit: Math.max(0, 1 - Math.abs(tile.wave - (col + row * 0.8))) * tile.live
                x: -13 + col * 17.5 + [0, 6, 10, 2][row]; y: -9 + row * 17.5
                width: 15; height: 15
                Rectangle { y: 2.5; width: 15; height: 14.5; radius: 4; color: key.main ? tile.t.mid : tile.t.deep }
                Rectangle { y: 2.4 * key.hit; width: 15; height: 14; radius: 4
                    gradient: Gradient {
                        GradientStop { position: 0; color: key.main ? tile.t.glow : Qt.tint(tile.t.mid, Tones.alpha(tile.t.glow, 0.6 * key.hit)) }
                        GradientStop { position: 1; color: key.main ? tile.t.hi : Qt.tint(tile.t.lo, Tones.alpha(tile.t.glow, 0.5 * key.hit)) } }
                    Rectangle { x: 2; y: 1.5; width: 11; height: 8.5; radius: 3; color: "white"; opacity: key.main ? 0.22 : 0.08 }
                }
            }
        }
    }
}

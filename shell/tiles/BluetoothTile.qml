// The rune, folded from two ribbons; it sends out rings.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    width: 52
    property real send: 0
    NumberAnimation on send { running: tile.live > 0.01; from: 0; to: 1; duration: 1700; loops: Animation.Infinite; onStopped: tile.send = 0 }
    Layer {
        depth: -0.8
        Repeater { model: 3
            Rectangle { required property int index; readonly property real p: tile.live > 0.01 ? (tile.send + index / 3) % 1 : index / 3 + 0.15
                width: 26 + 50 * p; height: width; radius: width / 2; x: 26 - width / 2; y: 26 - height / 2
                color: "transparent"; border.width: 1; border.color: tile.t.hi; opacity: (1 - p) * (0.35 + 0.35 * tile.live) } }
    }
    Layer {
        depth: 0.7
        Vec { d: "M16.5 17.5L35 35.5L26 44V8L35 16.5L16.5 34.5"; line: Tones.alpha(tile.t.deep, 0.45); w: 5.4; y: 1.6 }
        Vec { d: "M26 26L35 16.5L26 8V44L35 35.5L16.5 17.5"; line: tile.t.hi; w: 4.6 }
        Vec { d: "M16.5 34.5L35 16.5L26 8V26"; line: tile.t.glow; w: 4.6 }
    }
}

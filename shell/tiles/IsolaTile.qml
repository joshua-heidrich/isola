// The mark as a place: sun, island and its reflection. The sun rises under the
// pointer and the water moves.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    width: 64
    skyTop: t.mid
    skyBottom: t.top
    property real lap: 0
    NumberAnimation on lap { running: tile.live > 0.01; from: 0; to: 2 * Math.PI; duration: 2400; loops: Animation.Infinite; onStopped: tile.lap = 0 }
    Layer {
        depth: -0.7
        Item { x: 32; y: 17.5 - 3.5 * tile.live
            Glow { r: 30 + 5 * tile.live; color: tile.t.glow; core: 0.85 }
            Rectangle { x: -8; y: -8; width: 16; height: 16; radius: 8; gradient: Gradient { GradientStop { position: 0; color: "white" } GradientStop { position: 1; color: tile.t.glow } } } }
    }
    Layer { depth: -0.2; Vec { d: "M-6 35C2 28 9 27 16 31L20 35ZM44 35C50 28 58 27 70 33V35Z"; a: tile.t.lo; opacity: 0.8 } }
    Layer {
        depth: 0.4
        Vec { d: "M12 35.5A20 16 0 0 1 52 35.5Z"; a: tile.t.bottom; b: tile.t.deep; y0: 19; y1: 36 }
        Vec { d: "M16.5 29.5A20 16 0 0 1 32 19.8"; line: Tones.alpha(tile.t.glow, 0.55); w: 1.3 }
        Vec { d: "M-4 35.5H68V56H-4Z"; a: tile.t.lo; b: tile.t.deep; y0: 35; y1: 52 }
        Repeater { model: [[34, 38], [22, 42.6], [11, 47.2]]
            Rectangle { required property var modelData; required property int index
                width: modelData[0] * (1 + 0.16 * tile.live * Math.sin(tile.lap + index * 1.9)); height: 2.5; radius: 1.25
                x: 32 - width / 2 + 1.6 * tile.live * Math.sin(tile.lap + index); y: modelData[1]
                color: tile.t.glow; opacity: 0.95 - 0.22 * index } }
    }
}

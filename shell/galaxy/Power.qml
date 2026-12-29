// The processor: energy. The ring around the bolt closes with the load.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 78; skyTop: "#0b1420"; skyBottom: "#1a2836"
    property real pulse: 0
    NumberAnimation on pulse { running: tile.live > 0.01; from: 0; to: 1; duration: 1300 - 9 * tile.load; loops: Animation.Infinite; onStopped: tile.pulse = 0 }
    Layer { depth: -0.5
        Vec { d: "M-4 14H12L20 22M-4 38H12L20 30M82 14H66L58 22M82 38H66L58 30"; line: M.hull.mid; w: 2 }
        Vec { d: "M-4 14H12L20 22M-4 38H12L20 30M82 14H66L58 22M82 38H66L58 30"; line: tile.t.glow; w: 2; dash: [3, 9]; dashAt: -12 * tile.pulse; opacity: tile.live } }
    Layer { depth: 0.4
        Glow { x: 39; y: 26; r: 32; color: tile.t.glow; core: 0.12 + 0.5 * tile.load / 100 }
        Rectangle { x: 18; y: 5; width: 42; height: 42; radius: 21; antialiasing: true; color: "#0a111a"; border { width: 1; color: M.hull.mid } }
        Repeater { model: 20; Item { required property int index; x: 39; y: 26; rotation: -153 + index * 16.1
            readonly property real full: Math.max(0, Math.min(1, tile.load / 5 - index))
            Rectangle { x: -1.7; y: -19.6; width: 3.4; height: 5.6; radius: 1; antialiasing: true; color: M.mix("#223140", tile.t.glow, parent.full); Behavior on color { ColorAnimation { duration: 200 } } } } }
        Vec { x: 39; y: 26; d: "M3.5 -13L-8 2H-1L-3.5 13L8 -2.4H1Z"; a: tile.t.glow; b: tile.t.mid; y0: -13; y1: 13; opacity: tile.bare ? 1 : 0.55 } }
    Layer { depth: 1; Fig { x: 39; y: 26; text: tile.load; size: 20 } }
}

// Two gears in mesh. They turn under the pointer, and slowly while the system
// is at work.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property bool busy: false
    width: 66
    Spin { id: spin; speed: tile.hovered ? 75 : tile.busy ? 30 : 0 }
    function gear(n, ri, ro) {
        let s = ""; const st = 2 * Math.PI / n;
        for (let i = 0; i < n; i++) {
            const at = i * st, p = [[ri, -0.29], [ro, -0.17], [ro, 0.17], [ri, 0.29]].map(([r, k]) => (r * Math.cos(at + k * st)).toFixed(2) + " " + (r * Math.sin(at + k * st)).toFixed(2));
            s += (i ? "A" + ri + " " + ri + " 0 0 1 " : "M") + p[0] + "L" + p[1] + "A" + ro + " " + ro + " 0 0 1 " + p[2] + "L" + p[3];
        }
        return s + "A" + ri + " " + ri + " 0 0 1 " + (ri * Math.cos(-0.29 * st)).toFixed(2) + " " + (ri * Math.sin(-0.29 * st)).toFixed(2) + "Z";
    }
    function ring(r) { return "M" + r + " 0A" + r + " " + r + " 0 1 0 " + -r + " 0A" + r + " " + r + " 0 1 0 " + r + " 0Z"; }
    Layer {
        depth: 0.2
        Item { x: 17; y: 13.5
            Vec { rotation: -spin.angle * 12 / 8 + 14; d: tile.gear(8, 10.5, 14) + tile.ring(4.4); a: tile.t.mid; b: tile.t.lo; y0: -14; y1: 14 } }
    }
    Layer {
        depth: 0.7
        Item { x: 43; y: 33
            Item { rotation: spin.angle
                Vec { d: tile.gear(12, 18, 22); a: tile.t.hi; b: tile.t.mid; y0: -20; y1: 20 } }
            Vec { d: tile.ring(14.8) + tile.ring(6.4); a: tile.t.mid; b: tile.t.hi; y0: -15; y1: 15 }
            Item { rotation: spin.angle
                Repeater { model: 6; Item { required property int index; rotation: index * 60
                    Rectangle { x: -1.9; y: -12.6; width: 3.8; height: 3.8; radius: 1.9; color: tile.t.lo } } } }
            Vec { d: tile.ring(6.4); line: tile.t.glow; w: 1.4 } }
    }
}

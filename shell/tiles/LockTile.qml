// A padlock; under the pointer the shackle springs open.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    width: 56
    property real open: hovered ? 1 : 0
    Behavior on open { Spring { kind: "pop" } }
    Layer {
        depth: 0.1
        Item { width: 56; height: 52; y: -4.5 * tile.open
            Vec { d: "M19 28V18a9 9 0 0 1 18 0V28"; line: tile.t.hi; w: 5
                transform: Rotation { origin.x: 37; origin.y: 24; angle: 16 * tile.open } }
            Vec { d: "M20.6 18a7.5 7.5 0 0 1 6 -7.3"; line: Qt.rgba(1, 1, 1, 0.4); w: 1.3; opacity: 1 - tile.open } }
    }
    Layer {
        depth: 0.6
        Vec { d: "M16 22H40a5 5 0 0 1 5 5V43a5 5 0 0 1 -5 5H16a5 5 0 0 1 -5 -5V27a5 5 0 0 1 5 -5Z"; a: tile.t.mid; b: tile.t.lo; y0: 22; y1: 48 }
        Rectangle { x: 14; y: 22; width: 28; height: 1.2; radius: 0.6; color: tile.t.hi }
        Rectangle { x: 13; y: 24.5; width: 2; height: 20; radius: 1; color: "white"; opacity: 0.12 }
    }
    Layer {
        depth: 0.9
        Item { x: 28; y: 35; rotation: 90 * tile.open
            Rectangle { x: -4.2; y: -7; width: 8.4; height: 8.4; radius: 4.2; color: tile.t.deep }
            Vec { d: "M-1.6 -1H1.6L2.8 7H-2.8Z"; a: tile.t.deep }
            Rectangle { x: -1; y: -4.6; width: 2; height: 2; radius: 1; color: tile.t.glow; opacity: tile.open } }
    }
}

// The passwords: a chest, iron bound. Touched, it opens a gap and the gold shows.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    width: 60
    skyTop: "#4f3a28"; skyBottom: "#1c120a"
    property real lid: hovered ? 1 : 0
    Behavior on lid { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
    Layer { depth: -0.4; Glow { x: 30; y: 25; r: 30; color: "#ffd772"; core: 0.12 + 0.75 * tile.lid } }
    Layer { depth: 0.3; opacity: tile.lid
        Repeater { model: [[17, 25, 5], [25, 23, 5.5], [34, 23.5, 5], [42, 25, 5]]; Rectangle { required property var modelData; x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]; width: 2 * modelData[2]; height: width; radius: width / 2; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.mid } } } } }
    Layer { depth: 0.6
        Vec { d: "M9 26H51V45H9Z"; a: M.wood.lit; b: M.wood.lo; y0: 26; y1: 45 }
        Vec { d: "M9 32.3H51M9 38.6H51"; line: "#50000000"; w: 0.9 }
        Vec { d: "M12.5 26H17V45H12.5ZM43 26H47.5V45H43ZM9 43H51V45.6H9Z"; a: M.gold.lit; b: M.gold.lo; y0: 26; y1: 45 }
        Item { width: 60; height: 52; transform: Rotation { origin.x: 30; origin.y: 24; axis { x: 1; y: 0; z: 0 } angle: 48 * tile.lid } y: -5 * tile.lid
            Vec { d: "M9 26V19A11 10 0 0 1 20 9H40A11 10 0 0 1 51 19V26Z"; a: M.wood.hi; b: M.wood.mid; y0: 9; y1: 26 }
            Vec { d: "M10.2 15H49.8"; line: "#40000000"; w: 0.9 }
            Vec { d: "M12.5 26V13.2Q14.3 10.8 17 9.7V26ZM43 9.7Q45.7 10.8 47.5 13.2V26H43ZM9 23.6H51V26H9Z"; a: M.gold.hi; b: M.gold.mid; y0: 9; y1: 26 }
            Vec { d: "M25.5 22H34.5V29.5Q30 33.5 25.5 29.5Z"; a: M.gold.hi; b: M.gold.lo; y0: 22; y1: 32 }
            Vec { d: "M30 24.2A1.7 1.7 0 0 1 31 27.2L31.4 29.6H28.6L29 27.2A1.7 1.7 0 0 1 30 24.2Z"; a: M.gold.deep } } }
}

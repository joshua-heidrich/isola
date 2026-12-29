// The memory: the wood pile. Every log is a share of it that is in use.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 88
    skyTop: "#4f5b45"; skyBottom: "#1f2418"
    readonly property var spots: [[13, 40], [28.5, 40], [44, 40], [59.5, 40], [75, 40], [20.8, 27], [36.3, 27], [51.8, 27], [67.3, 27], [28.5, 14], [44, 14], [59.5, 14]]
    Layer { depth: -0.7; Vec { d: "M-4 30L6 8L16 28L25 5L36 28L47 7L57 27L68 4L78 28L86 10L94 30V56H-4Z"; a: "#3c4b34"; b: "#20291a"; y0: 4; y1: 46 } }
    Layer { depth: 0.5
        Repeater { model: tile.spots
            Item { id: log; required property var modelData; required property int index; x: modelData[0]; y: modelData[1]
                readonly property real full: Math.max(0, Math.min(1, tile.load / 100 * 12 - index))
                Rectangle { x: -7.3; y: -7.3; width: 14.6; height: 14.6; radius: 7.3; color: "#30000000"; border { width: 1; color: "#40e2c48c" } }
                Item { opacity: Math.min(1, log.full * 2); scale: 0.6 + 0.4 * log.full; y: -3 * tile.live * Math.max(0, 1 - Math.abs(index - 6) / 6); Behavior on opacity { NumberAnimation { duration: 200 } }
                    Rectangle { x: -7.6; y: -7.6; width: 15.2; height: 15.2; radius: 7.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.wood.lit } GradientStop { position: 1; color: M.wood.deep } } }
                    Rectangle { x: -6; y: -6; width: 12; height: 12; radius: 6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ecc48a" } GradientStop { position: 1; color: "#b07c42" } } }
                    Repeater { model: [4.2, 2.3]; Rectangle { required property real modelData; x: -modelData; y: -modelData; width: 2 * modelData; height: width; radius: modelData; color: "transparent"; antialiasing: true; border { width: 1; color: "#70804f22" } } }
                    Vec { d: "M0 0L4.6 -2.4M0 0L-2 4.8"; line: "#80603a18"; w: 0.8 } } } } }
    Layer { depth: 1; Glow { x: 44; y: 26; r: 24; color: "#140b03"; core: 0.82 } Fig { x: 44; y: 25.5; text: tile.load; size: 23; color: M.mix("#fffaf0", tile.t.ink, 0.5) } }
}

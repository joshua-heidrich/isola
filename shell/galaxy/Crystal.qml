// The memory: crystals. They light up one after the other as it fills.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 86; skyTop: "#0c1322"; skyBottom: "#1d2440"
    property real glint: -1
    NumberAnimation on glint { running: tile.live > 0.01; from: -1; to: 8; duration: 1700; loops: Animation.Infinite; onStopped: tile.glint = -1 }
    // place, height, half width, lean, order of lighting
    readonly property var gems: [[11, 22, 5, -20, 2], [75, 24, 5.4, 20, 3], [22, 33, 6.4, -13, 1], [64, 34, 6.4, 13, 4], [33, 41, 7.4, -5, 0], [54, 43, 7.6, 6, 5], [43.5, 30, 6, 0, 6]]
    Layer { depth: -0.3; Glow { x: 43; y: 46; r: 44; color: tile.t.glow; core: 0.15 + 0.5 * tile.load / 100 } }
    Layer { depth: 0.6
        Repeater { model: tile.gems
            Item { id: gem; required property var modelData; x: modelData[0]; y: 53; rotation: modelData[3]
                readonly property real h: modelData[1]; readonly property real w: modelData[2]
                readonly property real full: Math.max(0, Math.min(1, tile.load / 100 * 7 - modelData[4]))
                readonly property real shine: Math.max(0, 1 - Math.abs(tile.glint - modelData[4])) * tile.live
                readonly property color c: M.mix(M.mix("#2c3c58", tile.t.hi, full), "#ffffff", 0.45 * shine)
                Vec { d: "M" + -gem.w + " 0V" + (-gem.h + gem.w * 1.3) + "L0 " + -gem.h + "V0Z"; a: Qt.lighter(gem.c, 1.45); b: Qt.darker(gem.c, 1.2); y0: -gem.h; y1: 0 }
                Vec { d: "M0 0V" + -gem.h + "L" + gem.w + " " + (-gem.h + gem.w * 1.3) + "V0Z"; a: gem.c; b: Qt.darker(gem.c, 2.0); y0: -gem.h; y1: 0 }
                Vec { d: "M" + -gem.w * 0.35 + " 0V" + (-gem.h + gem.w * 1.9) + "L0 " + -gem.h + "L" + gem.w * 0.4 + " " + (-gem.h + gem.w * 1.9) + "V0Z"; a: "#80ffffff"; b: "#08ffffff"; y0: -gem.h; y1: 0; opacity: 0.35 + 0.65 * gem.full } } }
        Vec { d: "M-4 50Q20 45 43 48T90 47V56H-4Z"; a: "#1a2333"; b: "#0a0f18"; y0: 45; y1: 52 } }
    Layer { depth: 1; Fig { x: 43; y: 28; text: tile.load; size: 20 } }
}

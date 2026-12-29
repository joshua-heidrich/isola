// The processor: a field of wheat. It ripens with the load, and sways when
// somebody walks by.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 84
    skyTop: Theme.lightBase ? "#9cc3dc" : "#3f5f7c"; skyBottom: "#d9b878"
    property real wind: 0
    NumberAnimation on wind { running: tile.live > 0.01; from: 0; to: 6.283; duration: 2300 - 12 * tile.load; loops: Animation.Infinite }
    component Ear: Item {
        id: ear
        property real ripe
        readonly property color c: M.mix("#6e8f3a", "#ffcf57", ripe)
        Vec { d: "M0 0Q-1 -14 0 -26"; line: M.mix("#5a7a30", "#c9952f", ear.ripe); w: 1.3 }
        Repeater { model: 5; Vec { required property int index; y: -17 - index * 3.4; d: "M0 0C-4.4 -1 -4.6 -4.4 -3.4 -6C-1 -5 0 -3 0 0C0 -3 1 -5 3.4 -6C4.6 -4.4 4.4 -1 0 0Z"; a: Qt.lighter(ear.c, 1.15); b: Qt.darker(ear.c, 1.25); y0: -6; y1: 0 } }
        Vec { y: -34; d: "M0 0C-2 -2 -1.6 -5 0 -7C1.6 -5 2 -2 0 0Z"; a: Qt.lighter(ear.c, 1.2) }
    }
    Layer { depth: -0.6; Glow { x: 62; y: 12; r: 30; color: "#fff0c0"; core: 0.6 } Vec { d: "M-4 34Q24 27 50 32T90 29V56H-4Z"; a: "#8f9a55"; b: "#5e6a30"; y0: 28; y1: 48 } }
    Layer { depth: 0.2; Repeater { model: 10; Ear { required property int index; x: 6 + index * 8; y: 47; scale: 0.78; opacity: 0.7; ripe: Math.max(0, Math.min(1, tile.load / 10 - index)); rotation: tile.live * 5 * Math.sin(tile.wind - index * 0.5) - 2 } } }
    Layer { depth: 0.7; Repeater { model: 9; Ear { required property int index; x: 10 + index * 8; y: 52; ripe: Math.max(0, Math.min(1, tile.load / 100 * 9 - index)); rotation: tile.live * 6 * Math.sin(tile.wind - index * 0.55 + 0.4) + (index % 2 ? 3 : -3) } } }
    Layer { depth: 1; Glow { x: 42; y: 25; r: 26; color: "#1a0f05"; core: 0.62 } Fig { x: 42; y: 25; text: tile.load; size: 23; color: M.mix("#fffaf0", tile.t.ink, 0.5) } }
}

// The graphics card: the mine. The busier it is, the more of the vein glows;
// looked at, the pickaxe strikes.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int load: 0
    width: 84
    skyTop: "#5c5a58"; skyBottom: "#201d1c"
    property real hit: 0
    SequentialAnimation on hit { running: tile.live > 0.3; loops: Animation.Infinite; onStopped: tile.hit = 0
        NumberAnimation { to: -1; duration: 420; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 130; easing.type: Easing.InQuad } PauseAnimation { duration: 90 } NumberAnimation { to: 0; duration: 380; easing.type: Easing.OutSine } PauseAnimation { duration: Math.max(60, 700 - 7 * tile.load) } }
    readonly property var nuggets: [[31, 41, 5], [20, 43, 4.2], [42, 43, 4.6], [12, 37, 3.4], [51, 38, 4], [27, 32, 3.6], [59, 44, 3.6], [38, 33, 3.2], [68, 41, 3], [20, 31, 2.6]]
    Layer { depth: 0.1
        Vec { d: "M-4 56V34L7 22L18 20L27 12L40 17L52 21L64 30L76 33L90 42V56Z"; a: M.stone.lit; b: M.stone.deep; y0: 12; y1: 50 }
        Vec { d: "M27 12L40 17L33 28L18 20ZM52 21L64 30L52 34L40 17Z"; a: "#38ffffff"; b: "#10ffffff"; y0: 12; y1: 34 }
        Vec { d: "M-4 34L7 22L18 20L33 28L22 38L-4 46ZM33 28L52 34L46 50H22L22 38Z"; a: "#30000000"; b: "#50000000"; y0: 20; y1: 50 } }
    Layer { depth: 0.5
        Glow { x: 34; y: 40; r: 30; color: "#ffc53d"; core: 0.10 + 0.5 * tile.load / 100 }
        Repeater { model: tile.nuggets; Vec { required property var modelData; required property int index; x: modelData[0]; y: modelData[1]; readonly property real r: modelData[2]; readonly property real full: Math.max(0, Math.min(1, tile.load / 100 * 10 - index + 0.6))
            d: "M" + -r + " " + 0.2 * r + "L" + -0.5 * r + " " + -0.8 * r + "L" + 0.4 * r + " " + -r + "L" + r + " " + -0.1 * r + "L" + 0.6 * r + " " + 0.8 * r + "L" + -0.4 * r + " " + 0.9 * r + "Z"; a: M.mix(M.stone.lo, M.gold.hi, full); b: M.mix(M.stone.deep, M.gold.mid, full); y0: -r; y1: r } } }
    Layer { depth: 0.9; visible: !tile.bare || true
        Item { x: 73; y: 12; rotation: 14 - 26 * Math.min(0, -tile.hit) + (tile.hit < 0 ? 24 * -tile.hit : -20 * tile.hit)
            Rectangle { x: -1.6; y: -6; width: 3.2; height: 34; radius: 1.6; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.wood.hi } GradientStop { position: 1; color: M.wood.lo } } }
            Vec { d: "M-17 5Q-9 -7 0 -7Q9 -7 15 3Q8 -2 0 -1.6Q-9 -2 -17 5Z"; a: M.stone.hi; b: M.stone.lo; y0: -7; y1: 5 } } }
    Layer { depth: 1; Glow { x: 36; y: 25; r: 24; color: "#120d0a"; core: 0.78 } Fig { x: 36; y: 25; text: tile.load; size: 23; color: M.mix("#fffaf0", tile.t.ink, 0.5) } }
}

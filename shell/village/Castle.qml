// The town centre at the golden hour, its banner in the colour of the wallpaper.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    width: 66
    skyTop: Theme.lightBase ? "#7fb2d6" : "#33506e"; skyBottom: "#e9ae67"
    readonly property color team: Theme.palette.accent
    property real wave: 0
    NumberAnimation on wave { running: tile.live > 0.01; from: 0; to: 6.283; duration: 900; loops: Animation.Infinite }
    Layer { depth: -0.8
        Glow { x: 14; y: 36; r: 34; color: "#ffe2a0"; core: 0.8 }
        Vec { d: "M-4 40Q10 27 24 35T50 31T72 36V56H-4Z"; a: "#6f7a5c"; b: "#4c5a3c"; y0: 28; y1: 50; opacity: 0.8 } }
    Layer { depth: 0.2
        Vec { d: M.tower(26, 41, 13, 46, 3); a: M.stone.lit; b: M.stone.mid; y0: 13; y1: 46 }
        Vec { d: "M34 16H41V46H34Z"; a: "#38000000" }
        // The banner, flying from the keep
        Rectangle { x: 33; y: 4; width: 1.2; height: 10; color: M.gold.lo }
        Vec { readonly property real s: 2 * Math.sin(tile.wave); readonly property real c: 1.6 * Math.cos(tile.wave)
            d: "M34 4.5C39 " + (3 + s) + " 43 " + (7 + c) + " 49 " + (4.5 + s) + "L45.5 " + (7.8 + s) + "L49 " + (10.8 + s) + "C43 " + (13 + c) + " 39 " + (9 + s) + " 34 11Z"; a: Qt.lighter(tile.team, 1.1); b: Qt.darker(tile.team, 1.5); y0: 4; y1: 12 } }
    Layer { depth: 0.6
        Vec { d: M.tower(11, 23, 21, 48, 3); a: M.stone.hi; b: M.stone.mid; y0: 21; y1: 48 }
        Vec { d: M.tower(44, 56, 21, 48, 3); a: M.stone.hi; b: M.stone.mid; y0: 21; y1: 48 }
        Vec { d: "M18 24H23V48H18ZM51 24H56V48H51Z"; a: "#30000000" }
        Vec { d: M.tower(22, 45, 29, 48, 5, 2.6); a: M.stone.lit; b: M.stone.lo; y0: 29; y1: 48 }
        Vec { d: "M28 50V41.5A5.5 5.8 0 0 1 39 41.5V50Z"; a: M.wood.deep; b: M.wood.lo; y0: 36; y1: 48 }
        Vec { d: "M31 37V48M33.5 36V48M36 37V48M28 42H39"; line: "#a0b98b4a"; w: 0.8 }
        Repeater { model: [[16.2, 29], [48.8, 29], [32.8, 21]]; Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 1.9; height: 5; radius: 1; color: tile.live > 0.5 ? "#ffd878" : M.stone.deep; Behavior on color { ColorAnimation { duration: 300 } } } }
        Vec { d: "M12 34H16M19 38H22M13 42H17M46 36H49M52 40H55M46 44H50M25 38H27M40 44H43"; line: "#40000000"; w: 0.8 } }
    Layer { depth: 1; Vec { d: "M-4 47Q16 43 34 46T70 45V56H-4Z"; a: "#73863f"; b: "#4b5c28"; y0: 44; y1: 50 } }
}

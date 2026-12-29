// The time, seen from orbit: the sun comes up over the limb of the world, at
// night the moon does, and the cities are lit.
import QtQuick
import "../services"
import "../tiles"
import "../tiles/Sun.js" as Sun
import "Mat.js" as M
Tile {
    id: tile
    property date date
    width: 138
    readonly property var sun: Sun.now(date, Settings.weather)
    readonly property bool day: sun.day
    readonly property real along: sun.along
    function at(k) { const u = 2 * k - 1; return Qt.point(69 + 58 * u, 37 - 25 * (1 - Math.pow(Math.abs(u), 3))); }
    readonly property point here: at(along)
    skyTop: "#060b14"; skyBottom: day ? "#1d4c78" : "#101f38"
    Layer { depth: -1; Stars { anchors.fill: parent; count: 26 } }
    Layer { depth: -0.4
        Item { x: tile.here.x; y: tile.here.y
            Glow { r: 40 + 8 * tile.live; color: tile.day ? "#ffd58a" : "#b8d0ff"; core: 0.85 }
            Vec { visible: tile.day; opacity: 0.6 + 0.4 * tile.live; d: "M-30 0Q0 -0.8 30 0Q0 0.8 -30 0ZM0 -16Q0.8 0 0 16Q-0.8 0 0 -16Z"; a: "#ffffff" }
            Rectangle { x: -5.5; y: -5.5; width: 11; height: 11; radius: 5.5; color: tile.day ? "#fffdf0" : "#e8efff" } } }
    Layer { depth: 0.4
        Vec { d: "M-12 48Q69 28 150 48V60H-12Z"; line: M.beam.lit; w: 5; opacity: tile.day ? 0.30 : 0.14 }
        Vec { d: "M-12 48Q69 28 150 48V60H-12Z"; a: tile.day ? "#3f8fd0" : "#12263f"; b: tile.day ? "#123a62" : "#070e18"; y0: 37; y1: 52 }
        Vec { d: "M-12 48Q69 28 150 48"; line: tile.day ? "#d2f0ff" : "#5b8fc4"; w: 1.2 }
        Vec { visible: tile.day; d: "M20 45Q34 41 48 43Q40 46 28 47ZM74 42Q92 41 108 45Q96 47 84 45Z"; a: "#70dff5ff" }
        Repeater { model: tile.day ? 0 : 14; Rectangle { required property int index; x: 12 + index * 8.6 + (index * 37 % 5); y: 41.5 + Math.pow((index - 6.5) / 6.5, 2) * 4 + index % 3 * 1.6; width: 1.4; height: 1.4; radius: 0.7; color: "#ffd98a"; opacity: 0.5 + 0.25 * (index % 3) } } }
    Layer { depth: 1; Fig { x: 69; y: 24; size: 25; text: Qt.formatDateTime(tile.date, "HH:mm") } }
}

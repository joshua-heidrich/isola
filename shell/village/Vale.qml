// The time over the vale: sun and moon on their way, a mill on the hill.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
import "../tiles/Sun.js" as Sun
import "Mat.js" as M
Tile {
    id: tile
    property date date
    width: 146
    readonly property var sun: Sun.now(date, Settings.weather)
    readonly property bool day: sun.day
    readonly property real along: sun.along
    readonly property real dusk: day ? Math.pow(Math.abs(2 * along - 1), 4) : 0
    skyTop: day ? M.mix("#5b98c9", "#46546f", dusk) : "#101a33"
    skyBottom: day ? M.mix("#e4e0bd", "#f0a457", dusk) : "#33406a"
    function at(k) { const u = 2 * k - 1; return Qt.point(73 + 62 * u, 40 - 29 * (1 - Math.pow(Math.abs(u), 3))); }
    readonly property point here: at(along)
    Spin { id: sails; speed: tile.hovered ? 70 : 0; inertia: 1.4 }
    Layer { depth: -1
        Repeater { model: tile.day ? 0 : 20; Rectangle { required property int index; x: (index * 47 + 13) % 142; y: (index * 23 + 5) % 32; width: index % 4 ? 1.2 : 1.9; height: width; radius: 1; color: "#fff4d0"; opacity: 0.4 + 0.25 * (index % 3) } } }
    Layer { depth: -0.5
        Item { x: tile.here.x; y: tile.here.y
            Glow { r: 34 + 8 * tile.live; color: tile.day ? "#ffd987" : "#cdd8ff"; core: 0.8 }
            Rectangle { x: -6; y: -6; width: 12; height: 12; radius: 6; gradient: Gradient { GradientStop { position: 0; color: tile.day ? "#fffbe2" : "#ffffff" } GradientStop { position: 1; color: tile.day ? "#ffc45a" : "#b8c4ea" } } } } }
    Layer { depth: -0.1; Vec { d: "M-4 37Q20 24 44 34T96 31T150 35V56H-4Z"; a: tile.day ? "#8a9d6a" : "#26354a"; b: tile.day ? "#5d7244" : "#182338"; y0: 26; y1: 48 } }
    Layer { depth: 0.5
        Vec { d: "M-4 45Q30 35 66 42T120 37T150 40V56H-4Z"; a: tile.day ? "#6d8440" : "#1a2a30"; b: tile.day ? "#435424" : "#0f1a20"; y0: 36; y1: 50 }
        // The mill
        Vec { d: "M121.5 40L123.6 24H130.4L132.5 40Z"; a: tile.day ? M.stone.hi : "#58607a"; b: tile.day ? M.stone.lo : "#2a3048"; y0: 24; y1: 40 }
        Vec { d: "M122.6 24.5L127 18.5L131.4 24.5Z"; a: tile.day ? "#a04a2a" : "#3a2634" }
        Rectangle { x: 126; y: 28; width: 2; height: 4; radius: 1; color: tile.day ? M.wood.deep : "#ffcf6e" }
        Item { x: 127; y: 24; rotation: 20 + sails.angle
            Repeater { model: 4; Vec { required property int index; rotation: index * 90; d: "M-0.5 0V-13H0.5V0ZM0.5 -13H4V-3.5H0.5Z"; a: tile.day ? "#f2e6c8" : "#8d96b8"; b: tile.day ? "#b79c6a" : "#5a6284"; y0: -13; y1: 0 } } } }
    Layer { depth: 1; Fig { x: 66; y: 25; size: 26; text: Qt.formatDateTime(tile.date, "HH:mm"); color: "#fffaf0"; shade: "#c0120a04" } }
}

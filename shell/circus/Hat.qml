// A workspace: a hat. The one in use has the rabbit out.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property int number: 1
    property string icon: ""
    property bool ai: false
    property bool active: false
    width: active ? 66 : 48
    Behavior on width { Spring { kind: "pop" } }
    property real out: active ? 1 : 0
    Behavior on out { Spring { kind: "pop" } }
    paint: active ? "#d42a4c" : "#5c2a86"; by: 24
    Behavior on paint { ColorAnimation { duration: 300 } }
    readonly property real mx: width / 2
    readonly property real brim: 11 + 13 * out - 1.5 * live * (1 - out)
    // Stars on the way out
    Layer { depth: -0.3; Repeater { model: 7; Vec { required property int index; readonly property real th: -0.35 - index * 0.41; readonly property real p: (index * 0.37 + tile.time * 0.7) % 1; x: tile.mx + Math.cos(th) * (14 + 20 * p); y: tile.brim + Math.sin(th) * (8 + 20 * p); rotation: 200 * p; d: M.star(2.8, 0.42, index % 2 ? 4 : 5); a: index % 2 ? "#ffe066" : "#ffffff"; opacity: tile.live * Math.sin(Math.PI * p) } } }
    Layer { depth: 0.3
        Vec { x: tile.mx; y: tile.brim; d: "M-19 0A19 4 0 0 1 19 0Z"; a: "#0c0718" }
        Item { x: tile.mx; y: tile.brim + 1.6 + 26 * (1 - tile.out) - 11 * tile.live * (1 - tile.out); clip: false
            Item { y: tile.active ? -1.4 * Math.abs(Math.sin(tile.time * 8)) * tile.live : 0; Bunny { scale: 0.98; ear: 6 * Math.sin(tile.time * 11) * tile.live; look: Qt.point(tile.px, tile.py); wide: Math.sin(tile.time * 2.7) > 0.95 ? 0 : 1; chew: Math.sin(tile.time * 20) * tile.live } }
            Vec { d: "M-9 1Q-8 -4 -4.6 -3.4Q-2 -3 -3 1ZM9 1Q8 -4 4.6 -3.4Q2 -3 3 1Z"; a: "white"; visible: tile.out > 0.5 } } }
    Layer { depth: 0.7
        Item { x: tile.mx; y: tile.brim; rotation: 2.4 * Math.sin(tile.time * 12) * tile.live * (1 - tile.out)
            Vec { d: "M-16 0L-13.4 44H13.4L16 0Z"; a: "#4a3f63"; b: "#191226"; y0: 0; y1: 34 }
            Vec { d: "M-16 0L-13.4 44H-8L-10 0Z"; a: "#30ffffff" }
            Vec { d: "M-15.6 5L-15.2 11H15.2L15.6 5Q0 9 -15.6 5Z"; a: tile.active ? M.gold : M.velvet.hi; b: tile.active ? M.brass.mid : M.velvet.mid; y0: 5; y1: 12 }
            Vec { d: "M-20.6 -1.4A20.6 4.8 0 0 0 20.6 -1.4A20.6 6.8 0 0 1 -20.6 -1.4Z"; a: "#6a5c8c"; b: "#2a2040"; y0: -1; y1: 5 } } }
    Layer { depth: 1; visible: !tile.bare
        Fig { visible: tile.icon === "" && !tile.ai; x: tile.mx; y: tile.brim + (tile.active ? 18 : 23); text: tile.number; size: tile.active ? 19 : 22 }
        Text { visible: tile.icon !== ""; x: tile.mx - width / 2; y: tile.brim + (tile.active ? 17.6 : 23) - height / 2; text: tile.icon; color: tile.hue; style: Text.Outline; styleColor: "#0c0718"; font { family: Theme.font; pixelSize: tile.active ? 18 : 24 } }
        Repeater { model: tile.ai ? [[-2.4, 1, 9], [7.6, -6, 4.4], [6, 7, 3.4]] : []; Vec { required property var modelData; required property int index; readonly property real r: modelData[2] * (tile.active ? 0.84 : 1) * (1 + (index ? 0.4 : 0.1) * tile.live * Math.sin(tile.time * 7 + index)); x: tile.mx + modelData[0]; y: tile.brim + (tile.active ? 17.4 : 23) + modelData[1]
            d: "M0 " + -r + "Q" + r * 0.17 + " " + -r * 0.17 + " " + r + " 0Q" + r * 0.17 + " " + r * 0.17 + " 0 " + r + "Q" + -r * 0.17 + " " + r * 0.17 + " " + -r + " 0Q" + -r * 0.17 + " " + -r * 0.17 + " 0 " + -r + "Z"; a: "#fff0c0"; b: M.gold; y0: -8; y1: 8 } } }
}

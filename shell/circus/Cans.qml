// The link: two cans and a string.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property string kind: "ethernet"     // ethernet | wifi | none
    width: 76; paint: kind === "none" ? "#6a5a72" : hue === undefined ? "#2f9e6a" : Qt.darker(hue, 1.3); by: 26
    readonly property bool cut: kind === "none"
    component Can: Item { id: can; property int s: 1; property color wrap; property real shake: 0
        rotation: s * 14 + 9 * Math.sin(tile.time * 34) * shake
        Vec { d: "M-9 -11H9V11H-9Z"; a: "#ffffff"; b: "#98a2b6"; y0: -11; y1: 11 } Vec { d: "M-9 -6.4H9V6.8H-9Z"; a: can.wrap; b: Qt.darker(can.wrap, 1.6); y0: -7; y1: 7 } Vec { y: 0; d: M.star(4.6, 0.45); a: "#fff2d6" }
        Vec { d: "M-9 -9H9M-9 9H9"; line: "#7a8498"; w: 0.8 } Vec { d: "M-7 -10V10"; line: "#80ffffff"; w: 1.6 }
        Vec { d: "M-9 -11A9 2.8 0 0 0 9 -11A9 2.8 0 0 0 -9 -11Z"; a: "#5a6478"; b: "#c8d0e0"; y0: -14; y1: -8 } Vec { d: "M-9 -11A9 2.8 0 0 0 9 -11A9 2.8 0 0 0 -9 -11Z"; line: "#e8eef8"; w: 1 } }
    // The string: something is said, and heard
    Vec { visible: !tile.cut && tile.kind !== "wifi"; readonly property string path: { let p = "M24 34"; for (let i = 1; i <= 24; i++) { const x = 24 + i * 28 / 24, k = Math.sin(Math.PI * i / 24); p += "L" + x.toFixed(1) + " " + (34 + 3.4 * k * (1 - tile.live) + 5 * k * tile.live * Math.sin(i * 0.9 - tile.time * 26)).toFixed(1); } return p; } d: path; line: "#fff2d6"; w: 1.8 }
    Vec { visible: tile.cut; d: "M24 34Q28 44 " + (31 + 2 * Math.sin(tile.time * 5) * tile.live) + " 47M52 34Q49 44 " + (45 + 2 * Math.sin(tile.time * 5 + 1) * tile.live) + " 47"; line: "#fff2d6"; w: 1.8 }
    // Without a string: hearts and stars through the air
    Repeater { model: tile.kind === "wifi" ? 3 : 0; Vec { required property int index; readonly property real p: tile.live > 0.01 ? (tile.time * 0.9 + index / 3) % 1 : 0.2 + index * 0.3; x: 26 + 24 * p; y: 25 - 12 * Math.sin(Math.PI * p); rotation: 260 * p; d: M.star(3.6, 0.45); a: [M.gold, "#ff8ac8", "#8ae0ff"][index]; opacity: Math.sin(Math.PI * Math.min(1, p * 1.0 + 0.05)) } }
    Layer { depth: 0.6
        Can { x: 16; y: 31; s: -1; wrap: M.red; shake: tile.cut ? 0 : tile.live } Can { x: 60; y: 31; s: 1; wrap: M.blue; shake: tile.cut ? 0 : tile.live * Math.max(0, Math.sin(tile.time * 5)) }
        // An ear and a mouth
        Item { x: 13; y: 12; rotation: -20; scale: 1 + 0.14 * Math.abs(Math.sin(tile.time * 13)) * tile.live; Vec { d: "M-7 0C-4 -4.6 -1.6 -3 0 -2C1.6 -3 4 -4.6 7 0C4 5 -4 5 -7 0Z"; a: "#ff5a72"; b: "#c01838"; y0: -4; y1: 4 } Vec { d: "M-5.4 0Q0 " + (1 + 3 * tile.live * Math.abs(Math.sin(tile.time * 13))) + " 5.4 0Q0 -1.6 -5.4 0Z"; a: "#4a0614" } }
        Item { x: 63; y: 12; rotation: 12 * Math.sin(tile.time * 9) * tile.live; Vec { d: "M-4 6C-8 0 -6 -8 0 -8C6 -8 7 -1 3 2C1 4 2 8 -1.6 8C-3 8 -3.6 7 -4 6Z"; a: "#ffd0a8"; b: "#e09a6a"; y0: -8; y1: 8 } Vec { d: "M-3 -1C-3.6 -5 2.6 -6 2.8 -2C2.8 0 0 0.6 -0.4 3"; line: "#b86a3a"; w: 1.3 } } }
    Layer { depth: 1; visible: tile.cut; Vec { x: 38; y: 20; rotation: 14 * Math.sin(tile.time * 9) * tile.live; d: "M-6 -8L3 6M6 -8L-3 6"; line: "#e8eef8"; w: 2.4 } Repeater { model: tile.cut ? 2 : 0; Rectangle { required property int index; x: index ? 36 : 29.6; y: 25; width: 7; height: 7; radius: 3.5; color: "transparent"; antialiasing: true; border { width: 2; color: M.red } } } }
}

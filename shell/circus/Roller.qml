// The way into the settings: a bear on a gear.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property bool busy: false
    width: 60; paint: "#e07a1c"; by: 22
    property real turn: 0
    FrameAnimation { running: tile.live > 0.01; onTriggered: tile.turn += frameTime * 2.6 * tile.live }
    Timer { interval: 110; repeat: true; running: tile.busy && tile.visible && tile.live < 0.01; onTriggered: tile.turn += 0.16 }
    readonly property string cog: { let p = ""; const n = 11; for (let i = 0; i < n; i++) { const a = i * 2 * Math.PI / n, s = Math.PI / n; for (const v of [[19.4, -0.92], [24, -0.5], [24, 0.5], [19.4, 0.92]]) p += (p === "" ? "M" : "L") + (Math.cos(a + v[1] * s) * v[0]).toFixed(2) + " " + (Math.sin(a + v[1] * s) * v[0]).toFixed(2); } return p + "ZM9 0A9 9 0 1 0 -9 0A9 9 0 1 0 9 0Z"; }
    readonly property real run: Math.sin(turn * 5)
    Layer { depth: 0.3; Bearhead { x: 29; y: 14.6 - 1.4 * Math.abs(tile.run) * tile.live; scale: 0.66; rotation: 6 * tile.run * tile.live; joy: tile.live; look: Qt.point(tile.px + 0.2, tile.py + 0.3); wide: Math.sin(tile.time * 2.2) > 0.95 ? 0 : 1 } }
    Layer { depth: 0.6
        Item { x: 30; y: 45; rotation: tile.turn * 57.3; Vec { x: 0.6; y: -0.8; d: tile.cog; a: "#70401000" } Vec { d: tile.cog; a: "#f6f8fc"; b: "#8d97ab"; y0: -24; y1: 24 }
            Repeater { model: 6; Rectangle { required property int index; readonly property real a: index * Math.PI / 3; x: Math.cos(a) * 14 - 1.6; y: Math.sin(a) * 14 - 1.6; width: 3.2; height: 3.2; radius: 1.6; color: "#6a7690"; antialiasing: true } } }
        Rectangle { x: 25; y: 40; width: 10; height: 10; radius: 5; color: M.red; antialiasing: true } }
    Layer { depth: 0.8
        Repeater { model: 2; Rectangle { required property int index; readonly property real k: tile.live * (index ? 1 : -1) * tile.run; x: (index ? 38 : 13) + 2 * k; y: 21.4 + (index ? 1.6 : 1.6) - 2.4 * Math.max(0, k); width: 10; height: 7.4; radius: 3.7; rotation: index ? 18 : -18; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#b87644" } GradientStop { position: 1; color: "#7e4822" } } } } }
}

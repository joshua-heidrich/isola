// Half out of the sleeve of a song: a mirror ball.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: ball
    property Item tile
    property real angle
    width: 42; height: 42
    Item { x: 21; y: 21
        Glow { r: 34; color: "#ffb0f0"; core: 0.35 }
        Rectangle { x: -19; y: -19; width: 38; height: 38; radius: 19; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#f4f6ff" } GradientStop { position: 0.5; color: "#9aa4d0" } GradientStop { position: 1; color: "#3a3a72" } } }
        // Facets, row by row; they go round
        Repeater { model: 7; Item { id: row; required property int index; readonly property real la: (index - 3) * 0.40; readonly property real rr: 18.6 * Math.cos(la); y: 18.6 * Math.sin(la)
            Repeater { model: 7; Rectangle { required property int index; readonly property real lo: -1.45 + ((index / 7 + ball.angle / 360 * 4) % 1) * 2.9; readonly property real k: M.rnd(row.index * 9 + index + Math.floor(index / 7 + ball.angle / 360 * 4) * 0)
                x: row.rr * Math.sin(lo) - width / 2; y: -2.7; width: Math.max(0.6, row.rr * 0.36 * Math.cos(lo)); height: 5.6; radius: 0.8; antialiasing: true; color: ["#ff8ad0", "#8ae8ff", "#fff0a0", "#ffffff", "#b0a0ff"][Math.floor(k * 5)]; opacity: 0.25 + 0.65 * M.rnd(row.index * 5 + index * 3 + 2) } } } }
        Vec { d: "M-13 -8Q-9 -14 -2 -15"; line: "#d0ffffff"; w: 2 }
        Repeater { model: 2; Vec { required property int index; x: index ? 9 : -7; y: index ? -9 : 7; rotation: ball.angle; scale: 0.7 + 0.4 * Math.sin(ball.angle * 0.12 + index * 2); d: M.star(6, 0.16, 4); a: "white" } } }
}

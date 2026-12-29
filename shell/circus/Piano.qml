// The keyboard: a mouse dances on it.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    width: 70; paint: "#7a3fd6"; by: 22
    readonly property real beat: time * 3.2
    readonly property int key: [3, 5, 1, 4, 6, 2, 0, 3][Math.floor(beat) % 8]
    readonly property int before: [3, 5, 1, 4, 6, 2, 0, 3][(Math.floor(beat) + 7) % 8]
    readonly property real f: beat % 1
    readonly property real at: live > 0.01 ? (before + (key - before) * Math.min(1, f * 1.6)) : 3
    Layer { depth: 0
        Repeater { model: 3; Item { required property int index; readonly property real p: (tile.time * 0.6 + index / 3) % 1; x: 12 + index * 22 + 5 * Math.sin(p * 7); y: 24 - 20 * p; opacity: tile.live > 0.01 ? Math.sin(Math.PI * p) : 0.35; rotation: 14 * Math.sin(p * 9)
            Vec { d: index % 2 ? "M0 0V-10L8 -12V-2" : "M0 0V-11Q5 -9 5 -4"; line: "#fff2d6"; w: 1.7 } Rectangle { x: -4.6; y: -2; width: 5.2; height: 4; radius: 2; color: "#fff2d6"; antialiasing: true } Rectangle { visible: index % 2; x: 3.6; y: -4; width: 5.2; height: 4; radius: 2; color: "#fff2d6"; antialiasing: true } } } }
    Layer { depth: 0.5
        Rectangle { x: 0; y: 30; width: 70; height: 24; color: "#140a24" }
        Repeater { model: 7; Rectangle { required property int index; readonly property bool down: tile.live > 0.01 && index === tile.key && tile.f > 0.55; x: 4.6 + index * 8.75; y: down ? 34.4 : 32; width: 8; height: 20; radius: 1.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: "#d9cfe2" } } Rectangle { visible: parent.down; anchors.fill: parent; radius: 1.6; color: "#ffd75a"; opacity: 0.7 } } }
        Repeater { model: [0, 1, 3, 4, 5]; Rectangle { required property int modelData; x: 10.4 + modelData * 8.75; y: 32; width: 5.4; height: 9.4; radius: 1; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#1a1028" } GradientStop { position: 1; color: "#4a3a62" } } } } }
    Layer { depth: 1
        Item { x: 8.6 + tile.at * 8.75; y: (tile.live > 0.01 && tile.f > 0.55 ? 36 : 34) - 9 * Math.sin(Math.PI * Math.min(1, tile.f * 1.6)) * tile.live; scale: 1.06; rotation: 10 * Math.sin(tile.beat * 3.14) * tile.live
            Vec { d: "M6 -3C14 -1 14 -10 19 -9"; line: "#f0a8b8"; w: 1.5 }
            Vec { d: "M-5 -9L-9 " + (-13 - 3 * tile.live) + "M5 -9L9 " + (-12 - 4 * tile.live * Math.abs(Math.sin(tile.beat * 3.14))) + "M-3 -2V0.6M3 -2V0.6"; line: "#8d93a8"; w: 2.2 }
            Vec { d: "M-6.4 -1C-7.4 -9 -4 -12.6 0 -12.6C4 -12.6 7.4 -9 6.4 -1Z"; a: "#b9bfd2"; b: "#777d94"; y0: -12; y1: 0 } Vec { d: "M-3.6 -1C-4.4 -6 -2.6 -8.6 0 -8.6C2.6 -8.6 4.4 -6 3.6 -1Z"; a: "#eef0f6" }
            Rectangle { x: -12; y: -25.4; width: 10.4; height: 10.4; radius: 5.2; color: "#9aa0b6"; antialiasing: true } Rectangle { x: -10; y: -23.4; width: 6.4; height: 6.4; radius: 3.2; color: "#ffb8c8"; antialiasing: true } Rectangle { x: 1.6; y: -25.4; width: 10.4; height: 10.4; radius: 5.2; color: "#9aa0b6"; antialiasing: true } Rectangle { x: 3.6; y: -23.4; width: 6.4; height: 6.4; radius: 3.2; color: "#ffb8c8"; antialiasing: true }
            Vec { d: "M-7.6 -16C-7.6 -20.6 -4 -22 0 -22C4 -22 7.6 -20.6 7.6 -16C7.6 -12 3 -9.8 0 -9.8C-3 -9.8 -7.6 -12 -7.6 -16Z"; a: "#c8cee0"; b: "#8d93a8"; y0: -22; y1: -10 }
            Eyes { y: -16.8; gap: 6.4; r: 2; pupil: 0.62 } Rectangle { x: -1.5; y: -12.8; width: 3; height: 2.4; radius: 1.2; color: "#ff6a8a"; antialiasing: true }
            Vec { d: "M-4 -21.6H4V-28H-4ZM-6.4 -21H6.4"; a: "#2a1f3e" } Rectangle { x: -6; y: -22.4; width: 12; height: 1.8; radius: 0.9; color: "#2a1f3e" } Rectangle { x: -4; y: -24.4; width: 8; height: 1.8; color: M.red } } }
}

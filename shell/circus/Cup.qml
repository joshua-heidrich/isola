// Stay awake: a cup that has had too much of itself.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property bool on: false
    width: 62; paint: on ? "#f2542d" : "#3a4a9c"; by: 30
    Behavior on paint { ColorAnimation { duration: 400 } }
    property real up: on ? 1 : 0
    Behavior on up { Spring { kind: "smooth" } }
    readonly property real jit: on ? live : 0
    Layer { depth: 0.2
        // Off it snores, on it blows like an engine
        Repeater { model: 3; Text { required property int index; readonly property real p: (index / 3 + tile.time * 0.4) % 1; x: 42 + 8 * p; y: 13 - 12 * p; text: "z"; color: "white"; opacity: (1 - tile.up) * (tile.live > 0.01 ? 1 - p : [0.9, 0.5, 0][index]); font { family: "Lilita One"; pixelSize: 10 + 4 * index } } }
        Repeater { model: 8; Rectangle { required property int index; readonly property int s: index % 2 ? 1 : -1; readonly property real p: (index * 0.27 + tile.time * 1.5) % 1; readonly property real d: 5 + 9 * p; x: 28 + s * (15 + 14 * p) - d / 2; y: 21 - 16 * p - d / 2; width: d; height: d; radius: d / 2; color: "white"; antialiasing: true; opacity: 0.8 * tile.jit * (1 - p) } }
        Repeater { model: 3; Vec { required property int index; readonly property real p: (index / 3 + tile.time * 0.8) % 1; x: 20 + index * 8; y: 16 - 5 * (tile.live > 0.01 ? p : 0.3); d: "M0 0C-4 -4 4 -7 0 -11"; line: "white"; w: 2; opacity: 0.75 * tile.up * (tile.live > 0.01 ? Math.sin(Math.PI * p) : 0.7) } } }
    Layer { depth: 0.6
        Item { x: 28 + 1.6 * Math.sin(tile.time * 71) * tile.jit; y: 33 + 1.4 * Math.sin(tile.time * 83) * tile.jit; rotation: (1 - tile.up) * (9 + 2 * Math.sin(tile.time * 2) * tile.live) + 5 * Math.sin(tile.time * 47) * tile.jit
            Vec { d: "M15 -8H19A7 7 0 0 1 19 7H13"; line: "#d8c8b8"; w: 4 } Vec { d: "M15 -8H19A7 7 0 0 1 19 7H13"; line: "#ffffff"; w: 2 }
            Rectangle { x: -21; y: 14; width: 42; height: 4.4; radius: 2.2; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "white" } GradientStop { position: 1; color: "#cdbfae" } } }
            Vec { d: "M-17 -15H17V2C17 10 12 15 5 15H-5C-12 15 -17 10 -17 2Z"; a: "#ffffff"; b: "#dccfc0"; y0: -15; y1: 15 } Vec { d: "M-17 -9H17V-5.6H-17Z"; a: M.red } Vec { d: "M-17 -4.4H17V-3H-17Z"; a: M.gold }
            Rectangle { x: -17; y: -18; width: 34; height: 6; radius: 3; color: "#efe4d6"; antialiasing: true; border { width: 0.6; color: "#b8a898" } } Rectangle { x: -14.6; y: -16.8; width: 29.2; height: 3.6; radius: 1.8; color: "#4a2410"; antialiasing: true }
            Eyes { y: 2.4; gap: 13; r: 3.4 + 2.2 * tile.up; wide: tile.on ? 1.05 : 0; pupil: 0.24; red: true; at: Qt.point(0.5 * Math.sin(tile.time * 31) * tile.jit + tile.px * 0.4, 0) }
            Vec { d: tile.on ? "M-6 11.4L-4 9.6L-2 11.4L0 9.6L2 11.4L4 9.6L6 11.4" : "M-3 9.4Q0 11 3 9.4"; line: "#5a2a18"; w: 1.5 }
            Item { visible: tile.up < 0.98; opacity: 1 - tile.up; x: -2; y: -16; Vec { d: "M-14 0C-12 -12 0 -16 9 -10L21 -1L15 -0.4L12 -3Q-2 -5 -14 0Z"; a: "#7aa8ff"; b: "#3a62c8"; y0: -14; y1: 0 } Rectangle { x: 17; y: -3; width: 6; height: 6; radius: 3; color: "white"; antialiasing: true } } } }
}

// News: the monkey with the cymbals. Its drum says how much there is.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property int count: 0
    property bool quiet: false
    property bool fresh: false
    width: 70; paint: "#f08a24"; by: 20
    property real clash: 0               // 0 open .. 1 together
    property real spark: 0
    function ring() { crash.restart(); }
    onLiveChanged: if (live > 0.2 && !quiet && !crash.running) ring()
    SequentialAnimation { id: crash; loops: 5
        NumberAnimation { target: tile; property: "clash"; to: 1; duration: 90; easing.type: Easing.InQuad }
        ParallelAnimation { NumberAnimation { target: tile; property: "spark"; from: 1; to: 0; duration: 230 } NumberAnimation { target: tile; property: "clash"; to: 0; duration: 230; easing.type: Easing.OutBack } } }
    readonly property real mad: crash.running ? 1 : 0
    component Cymbal: Item { id: cy; property int s: 1; property real shut: tile.clash; x: 35 + s * (26 - 16 * shut); y: 20 - 2 * shut
        Vec { d: "M" + 6 * cy.s + " 4L" + 3 * cy.s + " 18"; line: "#8a4f26"; w: 5.4 }
        Item { rotation: cy.s * (10 - 4 * cy.shut)
            Rectangle { x: -5.4; y: -13; width: 10.8; height: 26; radius: 5.4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff3b8" } GradientStop { position: 0.45; color: "#ffc83c" } GradientStop { position: 1; color: "#a8661a" } } border { width: 0.8; color: "#7a4410" } }
            Rectangle { x: -2.4; y: -5; width: 4.8; height: 10; radius: 2.4; antialiasing: true; color: "#e09a2a"; border { width: 0.7; color: "#8a5212" } } } }
    Layer { depth: 0.4
        Rectangle { x: 20.4; y: 11.6; width: 9; height: 10; radius: 4.6; color: "#d99a6a"; antialiasing: true; border { width: 1.8; color: "#6a3a1a" } } Rectangle { x: 40.6; y: 11.6; width: 9; height: 10; radius: 4.6; color: "#d99a6a"; antialiasing: true; border { width: 1.8; color: "#6a3a1a" } }
        Vec { d: "M22 54C21 42 26 32 35 32C44 32 49 42 48 54Z"; a: M.velvet.hi; b: M.velvet.lo; y0: 32; y1: 52 }
        Item { x: 35; y: 18; rotation: tile.mad * 5 * Math.sin(tile.clash * 3) + (tile.quiet ? 9 : 0)
            Vec { d: "M-11 -1C-11 -9 -6 -12.6 0 -12.6C6 -12.6 11 -9 11 -1C11 8 7 13 0 13C-7 13 -11 8 -11 -1Z"; a: "#9a5a2c"; b: "#5c3014"; y0: -12; y1: 13 }
            Vec { d: "M0 -5C-3 -9.6 -9 -8 -9 -2.4C-9 1 -7 2.4 -7.4 5C-7 10 -4 11.6 0 11.6C4 11.6 7 10 7.4 5C7 2.4 9 1 9 -2.4C9 -8 3 -9.6 0 -5Z"; a: "#ffd8ae"; b: "#e0a070"; y0: -8; y1: 11 }
            Eyes { y: -2; gap: 8.4; r: 3 + 0.7 * tile.mad; wide: tile.quiet ? 0 : tile.fresh || tile.mad ? 1.12 : 0.85; at: tile.mad ? Qt.point(0, 0) : Qt.point(tile.px, tile.py); pupil: tile.mad ? 0.3 : 0.5 }
            Vec { d: "M-1.6 2.6H-1.4M1.4 2.6H1.6"; line: "#7a3f1a"; w: 1.4 }
            Vec { d: tile.quiet ? "M-2 7.4Q0 8.6 2 7.4" : "M-5.4 5.2Q0 7.2 5.4 5.2Q4.4 " + (8.4 + 2.6 * tile.mad) + " 0 " + (8.4 + 2.6 * tile.mad) + "Q-4.4 " + (8.4 + 2.6 * tile.mad) + " -5.4 5.2Z"; a: "white"; line: tile.quiet ? "#7a3f1a" : "transparent"; w: tile.quiet ? 1.2 : 0 }
            // Fez, or a night cap
            Vec { visible: !tile.quiet; d: "M-6 -11.4L-4.4 -18H4.4L6 -11.4Q0 -9 -6 -11.4Z"; a: "#e8364f"; b: "#8a1028"; y0: -18; y1: -10 } Vec { visible: !tile.quiet; d: "M0 -18Q6 -19 7 -13"; line: M.gold; w: 1.1 }
            Vec { visible: tile.quiet; d: "M-10.6 -6C-9 -15 0 -17 8 -13L17 -5L12 -5L9.6 -7Q0 -10 -10.6 -6Z"; a: "#7aa8ff"; b: "#2f55b8"; y0: -16; y1: -5 } Rectangle { visible: tile.quiet; x: 14; y: -6; width: 5; height: 5; radius: 2.5; color: "white"; antialiasing: true } } }
    Layer { depth: 0.9
        Cymbal { s: -1 } Cymbal { s: 1 }
        Repeater { model: 8; Vec { required property int index; x: 35; y: 18; rotation: index * 45 + 20; d: "M" + (7 + 16 * (1 - tile.spark)) + " 0H" + (13 + 18 * (1 - tile.spark)); line: "#fffbe0"; w: 2; opacity: tile.spark } }
        Repeater { model: 3; Text { required property int index; visible: tile.quiet; readonly property real p: (index / 3 + tile.time * 0.5) % 1; x: 50 + 8 * p; y: 14 - 12 * p; text: "z"; color: "white"; opacity: tile.live > 0.01 ? 1 - p : index === 0 ? 0.9 : index === 1 ? 0.5 : 0; font { family: "Lilita One"; pixelSize: 9 + 4 * index } } } }
    // The drum
    Layer { depth: 1; visible: tile.count > 0 && !tile.quiet
        Rectangle { x: 20; y: 33.4; width: 30; height: 17; radius: 5; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: "#e6cfa8" } } border { width: 2; color: tile.fresh ? M.red : "#2f6fd0" } }
        Fig { x: 35; y: 41.4; text: tile.count; size: 17; color: tile.fresh ? M.red : "#1f4a98"; edge: "white" } }
}

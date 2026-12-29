// The security score: held up by the strongest man in the world.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property string score: "–"
    property string next: ""
    property bool alarm: false
    width: next !== "" ? 124 : 78
    Behavior on width { Spring { kind: "snappy" } }
    paint: Qt.darker(hue, 1.15); bx: 39; by: 30
    readonly property real lift: (0.5 + 0.5 * Math.sin(time * 4.6 - 1.57)) * live
    readonly property real strain: Math.max(lift, alarm ? 0.8 : 0)
    readonly property real bar: 12.4 - 3.6 * lift
    Layer { depth: 0.4
        // Arms
        Repeater { model: 2; Item { required property int index; readonly property int s: index ? 1 : -1; x: 39
            Vec { d: "M" + 11 * s + " 40C" + 19 * s + " 41 " + 23 * s + " 36 " + 22 * s + " 30L" + 20 * s + " " + tile.bar; line: "#a85a34"; w: 9.4 } Vec { d: "M" + 11 * s + " 40C" + 19 * s + " 41 " + 23 * s + " 36 " + 22 * s + " 30L" + 20 * s + " " + tile.bar; line: "#f6bc92"; w: 7.6 }
            Rectangle { x: 21.6 * s - 5 - 0.6 * tile.lift; y: 27 - tile.lift; width: 10 + 1.2 * tile.lift; height: 10; radius: 5; color: "#f6bc92"; antialiasing: true } Vec { d: "M" + 18.6 * s + " 33Q" + 22 * s + " 36 " + 25 * s + " 32"; line: "#c87a50"; w: 1 } } }
        // Chest in leopard
        Vec { d: "M21 54C20 42 26 36.6 39 36.6C52 36.6 58 42 57 54Z"; a: "#f6bc92"; b: "#d08a5e"; y0: 36; y1: 54 }
        Vec { d: "M27 54L25 41L31 38Q39 46 47 38L53 41L51 54Z"; a: "#ffc94a"; b: "#e0902a"; y0: 38; y1: 54 } Repeater { model: [[29, 45], [48, 44], [33, 50], [45, 50], [39, 49]]; Rectangle { required property var modelData; x: modelData[0] - 1.6; y: modelData[1] - 1.2; width: 3.2; height: 2.6; radius: 1.3; color: "#6a3208"; antialiasing: true } } }
    Layer { depth: 0.7
        Item { x: 39; y: 28.6 + 0.8 * tile.lift; rotation: 2 * Math.sin(tile.time * 30) * tile.lift
            Vec { d: "M-9.4 -1C-9.6 -9 -6 -11.6 0 -11.6C6 -11.6 9.6 -9 9.4 -1C9.4 6 6 10.6 0 10.6C-6 10.6 -9.4 6 -9.4 -1Z"; a: M.mix("#ffd0a8", "#ff6a4a", 0.75 * tile.strain); b: M.mix("#dc9468", "#c8302a", 0.75 * tile.strain); y0: -11; y1: 10 }
            Vec { d: "M-9.6 -3C-10.4 -11 -5 -13 0 -12.4C5 -13 10.4 -11 9.6 -3C8 -7.6 4 -8.4 0 -7C-4 -8.4 -8 -7.6 -9.6 -3Z"; a: "#4a2410"; b: "#2a1206"; y0: -13; y1: -3 }
            Eyes { y: -1.4; gap: 8.6; r: 2.4 + 0.5 * tile.strain; at: Qt.point(tile.px, -0.6 * tile.lift); pupil: 0.52 - 0.14 * tile.strain } Vec { d: "M-7 " + (-5 + tile.strain) + "L-2.4 " + (-4.6 + 1.6 * tile.strain) + "M7 " + (-5 + tile.strain) + "L2.4 " + (-4.6 + 1.6 * tile.strain); line: "#2a1206"; w: 1.7 }
            Vec { d: "M0 2.6C-3 1 -7 2 -9 5C-11 7 -14 6 -15 3C-16 8 -11 10.4 -7 9C-4 8.6 -1 7 0 5.4C1 7 4 8.6 7 9C11 10.4 16 8 15 3C14 6 11 7 9 5C7 2 3 1 0 2.6Z"; a: "#5a2c12"; b: "#241004"; y0: 1; y1: 10; rotation: 4 * Math.sin(tile.time * 13) * tile.live }
            Repeater { model: tile.strain > 0.4 ? 2 : 0; Vec { required property int index; x: index ? 11 : -11; y: -8 - 3 * tile.lift; d: "M0 -3C1.6 -1 2 0.4 0 1.6C-2 0.4 -1.6 -1 0 -3Z"; a: "#c8f0ff" } } } }
    // The barbell: two plates and between them the score
    Layer { depth: 1
        Item { y: tile.bar
            Vec { d: "M5 0Q39 " + 3 * tile.lift + " 73 0"; line: "#5a6070"; w: 3.6 } Vec { d: "M5 -0.6Q39 " + (3 * tile.lift - 0.6) + " 73 -0.6"; line: "#e6eaf2"; w: 1.4 }
            Repeater { model: 2; Item { required property int index; x: index ? 71 : 7; Rectangle { x: -5; y: -12; width: 10; height: 24; radius: 4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#6a5a90" } GradientStop { position: 1; color: "#1e1534" } } border { width: 0.8; color: "#120a22" } } Rectangle { x: -2; y: -9; width: 1.6; height: 18; radius: 0.8; color: "#70ffffff" } } }
            Repeater { model: 2; Rectangle { required property int index; x: 39 + (index ? 20 : -20) - 5; y: -4; width: 10; height: 8.4; radius: 4; color: "#f6bc92"; antialiasing: true; border { width: 0.8; color: "#b06a40" } } }
            Rectangle { visible: !tile.bare; x: 22; y: -11.4; width: 34; height: 22; radius: 11; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.lit } GradientStop { position: 1; color: M.brass.lo } } Rectangle { anchors.fill: parent; anchors.margins: 1.8; radius: 9; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(tile.hue, 1.1) } GradientStop { position: 1; color: Qt.darker(tile.hue, 1.5) } } } }
            Fig { x: 39; y: 0; text: tile.score; size: 19 } } }
    Layer { depth: 0.9; visible: tile.next !== ""
        Vec { y: -2 * tile.live; d: "M84 28L89 22L94 28M89 22.5V34"; line: "white"; w: 2.8 } Fig { x: 107; y: 27; text: tile.next; size: 20 } }
}

// The weather, as a stage hand would do it: painted boards on strings, and
// somebody above with a watering can.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property string sky: "partly"        // sunny partly cloud fog rain snow pour storm
    property string temp
    property bool day: true
    readonly property bool wet: sky === "rain" || sky === "pour" || sky === "storm"
    readonly property bool bright: sky === "sunny" || sky === "partly"
    width: 104; paint: !day ? "#27256e" : bright ? "#2aa3e8" : sky === "storm" ? "#4a4470" : "#5f86a8"; bx: 74; by: 18; rays: bright && day ? 0.2 : 0.06
    readonly property real sway: Math.sin(time * 3.4) * live
    component Board: Item { id: bd; property real long: 10; property real k: 1; property bool dark: false
        Vec { d: "M-8 -40L-8 " + (bd.long + 4) + "M10 -40L10 " + (bd.long + 2); line: "#a0fff2d6"; w: 0.8 }
        Item { y: bd.long; scale: bd.k; transformOrigin: Item.TopLeft
            Vec { x: 1; y: 1.6; d: "M-17 14A6 6 0 0 1 -14 3A8 8 0 0 1 0 -1.6A6.6 6.6 0 0 1 11 3A5.6 5.6 0 0 1 14 14Z"; a: "#50000000" }
            Vec { d: "M-17 14A6 6 0 0 1 -14 3A8 8 0 0 1 0 -1.6A6.6 6.6 0 0 1 11 3A5.6 5.6 0 0 1 14 14Z"; a: bd.dark ? "#a6afc6" : "#ffffff"; b: bd.dark ? "#66708c" : "#cfe0f0"; y0: -4; y1: 14 }
            Vec { d: "M-12.6 6Q-10 2.4 -6.6 4.4M0 2.4Q3.6 -0.4 6.6 3"; line: bd.dark ? "#66708c" : "#a8c4dc"; w: 1.1 } } }
    // Sun or moon, on a string
    Layer { depth: -0.5; visible: tile.bright || !tile.day
        Item { x: 76; y: -20; rotation: 7 * tile.sway
            Vec { d: "M0 0V30"; line: "#a0fff2d6"; w: 0.9 }
            Item { y: 41; visible: tile.day
                Item { rotation: tile.time * 40; Vec { d: M.star(18, 0.66, 12); a: "#ffb52e" } Vec { rotation: 15; d: M.star(15.4, 0.72, 12); a: "#ffd84d" } }
                Rectangle { x: -10; y: -10; width: 20; height: 20; radius: 10; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff0a0" } GradientStop { position: 1; color: "#ffb52e" } } border { width: 0.8; color: "#c87a10" } }
                Eyes { y: -2.4; gap: 8; r: 2.1; at: Qt.point(tile.px, tile.py); wide: Math.sin(tile.time * 2.1 + 1) > 0.93 ? 0 : 1 } Vec { d: "M-5 2.6Q0 " + (7 + 2 * tile.live) + " 5 2.6"; line: "#8a3a08"; w: 1.4 }
                Rectangle { x: -8.4; y: 0.6; width: 3.6; height: 2.8; radius: 1.4; color: "#80ff6a3a" } Rectangle { x: 4.8; y: 0.6; width: 3.6; height: 2.8; radius: 1.4; color: "#80ff6a3a" } }
            Item { y: 41; visible: !tile.day; rotation: -8
                Vec { d: "M4 -13A13 13 0 1 0 11 7A11 11 0 0 1 4 -13Z"; a: "#fff6c8"; b: "#ffcf5a"; y0: -13; y1: 13 }
                Vec { x: -5; y: -1; d: "M-2.6 0Q0 1.8 2.6 0"; line: "#7a4a10"; w: 1.2 } Vec { d: "M-5 5.6Q-2 7.6 1 6"; line: "#7a4a10"; w: 1.1 }
                Vec { d: "M-13 -5C-13 -14 -4 -19 5 -13.4L15 -12L4.6 -11C-2 -11 -8 -9 -13 -5Z"; a: M.red; b: M.velvet.lo; y0: -17; y1: -5 } Rectangle { x: 13; y: -14.4; width: 4.6; height: 4.6; radius: 2.3; color: "white"; antialiasing: true } } } }
    Layer { depth: -0.6; visible: !tile.day; Repeater { model: 9; Vec { required property int index; x: 6 + (index * 41) % 94; y: 6 + (index * 19) % 26; d: M.star(1.9, 0.4, 4); a: "#ffe9a0"; opacity: 0.4 + 0.5 * tile.live * Math.sin(tile.time * 6 + index) } } }
    Layer { depth: 0.1; visible: tile.sky !== "sunny" && tile.sky !== "fog"
        Board { x: 90 + 3 * tile.sway; long: tile.bright ? 25 : 12; k: tile.bright ? 0.8 : 1; dark: tile.wet; rotation: -4 * tile.sway }
        Board { visible: !tile.bright; x: 26 - 4 * tile.sway; long: 5; k: 0.8; dark: tile.wet; rotation: 5 * tile.sway } }
    // The hand with the can (rain) or the salt (snow)
    Layer { depth: 0.6; visible: tile.wet || tile.sky === "snow"
        Item { x: 70; y: 6; rotation: (tile.sky === "snow" ? 0 : -16) - 9 * tile.live + 5 * Math.sin(tile.time * (tile.sky === "snow" ? 18 : 5)) * tile.live
            Vec { visible: tile.wet; d: "M-9 -5H8V9H-9ZM-9 5L-19 -3L-21 -1L-9 9.6Z"; a: "#ff7a5a"; b: "#b02a3a"; y0: -6; y1: 10 } Vec { visible: tile.wet; d: "M-23.4 -1.6L-18 -6.4L-17 -3.4L-21 0.6Z"; a: "#ffb09a" } Vec { visible: tile.wet; d: "M7 -3C15 -4 15 7 7 6"; line: "#b02a3a"; w: 2 }
            Vec { visible: tile.sky === "snow"; rotation: 180; d: "M-6 -8L6 -8L7 8H-7Z"; a: "#d8e6f4"; b: "#8aa4be"; y0: -8; y1: 8 } Vec { visible: tile.sky === "snow"; d: "M-6.6 6H6.6Q6 12 0 12Q-6 12 -6.6 6Z"; a: M.brass.lit; b: M.brass.mid; y0: 6; y1: 12 }
            Rectangle { x: 6; y: -6; width: 11; height: 10; radius: 5; color: "white"; antialiasing: true; border { width: 0.8; color: "#b8a8b0" } } Vec { d: "M12 -5L24 -18"; line: M.gold; w: 8 } } }
    Layer { depth: 0.4; visible: tile.wet || tile.sky === "snow"
        Repeater { model: tile.sky === "pour" ? 20 : 13
            Item { required property int index; readonly property bool snow: tile.sky === "snow"; readonly property real p: (index * 0.618 + tile.time * (snow ? 0.5 : 1.5)) % 1
                x: 50 - (snow ? -20 : 0) + (index * 7.3 % 1 - 0.5) * 8 - (snow ? 1 : 1.0) * (6 + index * 47 % 46) * p; y: 6 + 48 * p * (snow ? 1 : p * 0.6 + 0.4)
                Vec { visible: !parent.snow; d: "M0 -4C2 -1 2.4 0.4 2.4 1.6A2.4 2.4 0 0 1 -2.4 1.6C-2.4 0.4 -2 -1 0 -4Z"; a: "#c8f0ff"; b: "#4ab0f0"; y0: -4; y1: 4 }
                Vec { visible: parent.snow; rotation: tile.time * 90 + index * 40; d: M.star(2.6, 0.4, 6); a: "white" } } } }
    Layer { depth: 0.3; visible: tile.sky === "storm"
        Item { x: 40; y: -6; rotation: 10 * tile.sway; Vec { d: "M0 0V12"; line: "#a0fff2d6"; w: 0.9 } Vec { y: 11; d: "M4 0L-6 15H0L-4 27L9 10H2L8 0Z"; a: "#fff3a0"; b: "#ffb01e"; y0: 0; y1: 27; opacity: tile.live > 0.3 && Math.sin(tile.time * 17) > 0.6 ? 0.3 : 1 } Vec { y: 11; d: "M4 0L-6 15H0L-4 27L9 10H2L8 0Z"; line: "#c07a10"; w: 0.8 } } }
    // Fog comes out of a machine
    Layer { depth: 0.4; visible: tile.sky === "fog"
        Repeater { model: 9; Rectangle { required property int index; readonly property real p: (index / 9 + tile.time * 0.22) % 1; x: 88 - 92 * p - width / 2; y: 34 - 12 * p + 5 * Math.sin(index * 2) - height / 2; width: 10 + 26 * p; height: 0.8 * width; radius: height / 2; color: "white"; antialiasing: true; opacity: 0.55 * (1 - 0.6 * p) } }
        Vec { d: "M84 32H106V48H84Z"; a: "#5a5f78"; b: "#23263a"; y0: 32; y1: 48 } Vec { d: "M80 34L86 31V44L80 41Z"; a: M.brass.lit; b: M.brass.lo; y0: 31; y1: 44 } }
    // Cardboard hills
    Layer { depth: 0.7
        Vec { d: "M-4 56V45Q10 38 26 44T60 43T108 44V56Z"; a: tile.day ? "#6cc04a" : "#2f6a58"; b: tile.day ? "#2f8a3a" : "#173f3c"; y0: 40; y1: 54 } Vec { d: "M-4 45Q10 38 26 44T60 43T108 44"; line: "#80ffffff"; w: 1 } }
    Layer { depth: 1; Fig { x: 30; y: 25; text: tile.temp; size: 24 } }
}

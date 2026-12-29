// A villager, about 70 high, standing on its own origin and looking to the
// right. `walk` sets the legs going along `step`, `arm` lifts the hand with the
// tool (degrees), `joy` throws both up.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: v
    property real step: 0                // radians
    property real walk: 0                // 0..1
    property real arm: 0
    property real joy: 0
    property string tool: ""             // hammer pick torch flag sack stone ""
    property int kind: 0
    property int dir: 1
    property real size: 1
    readonly property color cloth: ["#3f6fa8", "#a8442f", "#6f8a3a", "#c08a2c", "#7a4f8c", "#4d7f78"][kind % 6]
    readonly property color skin: ["#f0c39a", "#d99e72", "#b87a50", "#f3cda8", "#8a5a3c"][(kind * 3 + 1) % 5]
    readonly property color hair: ["#4a2c16", "#c98a3a", "#1f1712", "#a8a090", "#7a3a1a"][(kind * 2) % 5]
    readonly property bool capped: kind % 3 === 1
    readonly property bool hatted: kind % 3 === 0
    readonly property bool bearded: kind % 2 === 0
    width: 0; height: 0
    transform: Scale { xScale: v.dir * v.size; yScale: v.size }
    Rectangle { x: -15; y: -3.5; width: 30; height: 7; radius: 3.5; color: "#40000000"; antialiasing: true }
    Item {
        y: -2.2 * Math.abs(Math.sin(v.step)) * v.walk - 13 * v.joy
        rotation: 5 * v.walk
        // The arm behind
        Item { x: -1; y: -41; rotation: v.joy > 0 ? -165 * v.joy : 32 * Math.sin(v.step) * v.walk + 12
            Vec { d: "M-3 -1C-4 7 -3 13 -1.5 18H3C4 12 4.4 6 3.4 -1Z"; a: Qt.darker(v.cloth, 1.35) }
            Rectangle { x: -2.6; y: 16.5; width: 6; height: 6.4; radius: 3; color: Qt.darker(v.skin, 1.18); antialiasing: true } }
        Repeater { model: 2
            Item { required property int index; x: index ? 2.6 : -2.2; y: -21; rotation: (index ? -1 : 1) * 34 * Math.sin(v.step) * v.walk
                Vec { d: "M-3.6 -2L-3 13H3L3.8 -2Z"; a: index ? "#7a5a38" : "#5e4328"; b: index ? "#5e4328" : "#432e1a"; y0: 0; y1: 13 }
                Vec { d: "M-3.6 12H3.2C4 15 8 16 8.6 18.4Q9 21 7 21H-3.6Q-4.6 16 -3.6 12Z"; a: "#4a3018"; b: "#2a190b"; y0: 12; y1: 21 } } }
        // Tunic, belt, a patch
        Vec { d: "M-6.6 -43Q0 -47 6.8 -43C9 -36 9.6 -26 11.4 -15.4Q0 -11.6 -11.2 -15.4C-9.4 -26 -9 -36 -6.6 -43Z"; a: Qt.lighter(v.cloth, 1.22); b: Qt.darker(v.cloth, 1.4); y0: -44; y1: -14 }
        Vec { d: "M-9.7 -25.6Q0 -22 9.9 -25.6L10.3 -22Q0 -18.4 -10.2 -22Z"; a: "#6b431d"; b: "#3f2610"; y0: -26; y1: -18 }
        Rectangle { x: 1; y: -23.4; width: 4.6; height: 4; radius: 1; color: "transparent"; border { width: 1.2; color: M.gold.lit } }
        // Head
        Item { x: 1.4; y: -44; rotation: -8 * v.joy + 3 * Math.sin(v.step * 2) * v.walk
            Rectangle { x: -3; y: -4; width: 6; height: 6; color: Qt.darker(v.skin, 1.2) }
            Vec { d: "M-7.4 -11C-7.4 -17 -4 -19.6 0.4 -19.6C5.4 -19.6 7.8 -16 7.8 -11.6L10.4 -8.4Q10.4 -7 8 -7C7.6 -3 5 -1.2 1 -1.2C-4 -1.2 -7.4 -5 -7.4 -11Z"; a: v.skin; b: Qt.darker(v.skin, 1.16); y0: -18; y1: -2 }
            Rectangle { x: 3.6; y: -13; width: 2.2; height: 2.8; radius: 1.1; color: "#26160c" }
            Vec { visible: v.bearded; d: "M-7 -8C-3 -6 1 -7 3 -5.6L8 -6.4C8.4 -1 5 3.4 0.6 3.4C-4.6 3.4 -7.4 -2 -7 -8Z"; a: v.hair; b: Qt.darker(v.hair, 1.4); y0: -7; y1: 3 }
            Vec { visible: v.joy > 0.3 || !v.bearded; d: "M3 -5.4Q5 -3 7 -5.8Q5.4 -5 3 -5.4Z"; a: "#7a2a1c" }
            Vec { d: "M-8 -9C-9.6 -18 -5 -22 0.6 -21.6C5.6 -21.4 8.4 -18.4 8 -14.6C4 -16.4 -1 -17 -3.6 -13.6C-4.4 -12 -5 -9.6 -5.4 -7.6Z"; a: v.hair; b: Qt.darker(v.hair, 1.3); y0: -21; y1: -8 }
            Vec { visible: v.hatted; d: "M-14 -15.4Q0 -19.6 14 -15.4Q14.6 -13.4 12 -13.6Q0 -17 -12 -13.6Q-14.6 -13.4 -14 -15.4ZM-7.4 -17C-7 -24 -4 -26.6 0.4 -26.6C5 -26.6 7.4 -23.6 7.8 -17Q0 -19.4 -7.4 -17Z"; a: "#f0cf7a"; b: "#b98a35"; y0: -26; y1: -13 }
            Vec { visible: v.capped; d: "M-8.6 -13C-9 -21 -3 -24.6 2 -23.6C6.6 -22.8 8.8 -19 8.6 -15Q1 -18.6 -3.4 -14.6L-4.4 -7Q-7.6 -7.6 -8.6 -13Z"; a: Qt.lighter(v.cloth, 1.1); b: Qt.darker(v.cloth, 1.5); y0: -24; y1: -8 } }
        // What it carries on the shoulder
        Item { visible: v.tool === "sack"; x: -8; y: -44
            Vec { d: "M-13 -7C-14 -15 -8 -18 -1 -17L4 -20L6 -17L3 -14C9 -9 9 4 2 8C-6 11 -14 6 -13 -7Z"; a: "#d8b98a"; b: "#8f6b3c"; y0: -18; y1: 9 }
            Vec { d: "M1 -17.4L4.4 -13.4"; line: "#5a3c1c"; w: 1.8 } Vec { d: "M-8 -6Q-6 2 -1 4"; line: "#7a5a30"; w: 1.1 } }
        Item { visible: v.tool === "stone"; x: 8; y: -40; rotation: -4
            Rectangle { x: -4; y: -11; width: 22; height: 15; radius: 2; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.stone.hi } GradientStop { position: 1; color: M.stone.lo } } border { width: 1; color: M.stone.deep } } }
        // The arm in front, with the tool in its hand
        Item { x: 0.6; y: -40; rotation: v.joy > 0 ? -150 * v.joy - 12 * Math.sin(v.step * 2) : v.tool === "sack" ? -150 : v.tool === "stone" ? -72 : -v.arm - 32 * Math.sin(v.step) * v.walk * (v.arm > 0 ? 0 : 1) - 8
            Vec { d: "M-3.6 -2C-4.6 6 -3.6 12 -2 17H3C4.2 11 4.8 5 3.8 -2Z"; a: Qt.lighter(v.cloth, 1.1); b: Qt.darker(v.cloth, 1.25); y0: -2; y1: 17 }
            Rectangle { x: -2.8; y: 15.6; width: 6.8; height: 7; radius: 3.3; color: v.skin; antialiasing: true }
            Item { x: 0.6; y: 19
                Item { visible: v.tool === "hammer"; rotation: 96
                    Rectangle { x: -1.4; y: -22; width: 2.8; height: 26; radius: 1.2; color: "#9a6a34" }
                    Rectangle { x: -7; y: -28; width: 14; height: 8.4; radius: 1.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#c9cdd2" } GradientStop { position: 1; color: "#5d6268" } } border { width: 0.8; color: "#33373c" } } }
                Item { visible: v.tool === "pick"; rotation: 96
                    Rectangle { x: -1.4; y: -25; width: 2.8; height: 29; radius: 1.2; color: "#9a6a34" }
                    Vec { d: "M-15 -20Q0 -33 15 -20Q0 -27 -15 -20Z"; a: "#d5d9de"; b: "#6a7077"; y0: -30; y1: -20 } }
                Item { visible: v.tool === "torch"; rotation: 172
                    Rectangle { x: -1.6; y: -20; width: 3.2; height: 24; radius: 1.4; color: "#6e4520" }
                    Glow { y: -26; r: 26; color: "#ffb040"; core: 0.7 }
                    Vec { y: -20; d: "M-5 0C-8 -7 -2 -9 -1 -17C5 -12 8 -5 5 0Z"; a: "#ffe58a"; b: "#ff7a1a"; y0: -17; y1: 0; scale: 1 + 0.12 * Math.sin(v.step * 5) } }
                Item { visible: v.tool === "flag"; rotation: v.joy > 0 ? 172 : 60
                    Rectangle { x: -1.2; y: -48; width: 2.4; height: 54; radius: 1; color: "#8a5a2e" }
                    Vec { d: "M1 -47Q10 -51 18 -46T34 -46V-26Q26 -30 18 -26T1 -27Z"; a: v.cloth; b: Qt.darker(v.cloth, 1.4); y0: -48; y1: -26 } } } }
    }
}

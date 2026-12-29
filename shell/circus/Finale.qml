// The system is up to date: everybody into the ring.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    ms: 8500
    readonly property real time: t * ms / 1000
    readonly property real inn_: back(span(0, 0.08))
    readonly property real off: inn(span(0.92, 1))
    readonly property real ground: height - 26
    readonly property real cx: width / 2
    Rectangle { anchors.fill: parent; color: "#14062a"; opacity: 0.55 * act.during(0, 1, 0.07) }
    // Spotlights
    Repeater { model: 4; Vec { required property int index; x: act.width * (0.12 + index * 0.253); y: -40; rotation: 16 * Math.sin(act.time * 1.3 + index * 1.7) + (1.5 - index) * 9; d: "M-16 0L-170 " + act.height * 1.2 + "H170L16 0Z"; a: M.alpha(["#fff0a0", "#ff9ad0", "#9ae4ff", "#c8ffa0"][index], 0.55); b: M.alpha(["#fff0a0", "#ff9ad0", "#9ae4ff", "#c8ffa0"][index], 0.02); y0: 0; y1: act.height * 1.1; opacity: act.during(0.03, 0.96, 0.05) } }
    Repeater { model: 7; Rocket { required property int index; x: act.width * (0.10 + 0.8 * ((index * 0.37 + act.seed) % 1)); y: act.height * (0.16 + 0.26 * act.rnd(index)); climb: act.height * 0.7; r: 240; p: act.span(0.12 + index * 0.10, 0.30 + index * 0.10); color: ["#ffd84d", "#ff7ab8", "#7ad8ff", "#a0ff8a"][index % 4] } }
    // The ring
    Vec { d: "M" + (act.cx - 860) + " " + (act.ground + 40) + "Q" + act.cx + " " + (act.ground - 46) + " " + (act.cx + 860) + " " + (act.ground + 40) + "V" + (act.height + 60) + "H" + (act.cx - 860) + "Z"; a: "#ffd98a"; b: "#b87a3a"; y0: act.ground - 20; y1: act.height; y: 300 * (1 - act.inn_) + 300 * act.off }
    Item { x: act.cx; y: act.ground + 400 * (1 - act.inn_) + 500 * act.off
        // Elephants left and right, on their stands
        Repeater { model: 2; Item { required property int index; readonly property int s: index ? 1 : -1; x: s * 520; Vec { d: "M-120 14L-100 -46H100L120 14Z"; a: M.red; b: M.velvet.lo; y0: -46; y1: 14 } Rectangle { x: -108; y: -56; width: 216; height: 14; radius: 7; color: M.gold; antialiasing: true } Vec { y: -16; d: M.star(18, 0.45); a: M.gold }
            Jumbo { y: -56; size: 1.5; dir: -parent.s; step: 0.8 * Math.sin(act.time * 5); up: 0.6 + 0.4 * Math.sin(act.time * 5) } } }
        // Bears in between
        Repeater { model: 2; Item { required property int index; readonly property int s: index ? 1 : -1; x: s * (285 + 40 * Math.sin(act.time * 2.2)); y: -38; rotation: 6 * Math.cos(act.time * 2.2) * s; Bear { scale: 1.3; dir: -parent.s; turn: act.time * 9; joy: 1 } } }
        // The pyramid
        Repeater { model: 6; Clown { required property int index; readonly property int row: index < 3 ? 0 : index < 5 ? 1 : 2; readonly property real come: act.back(act.span(0.08 + 0.03 * index, 0.16 + 0.03 * index)); x: [-96, 0, 96, -48, 48, 0][index]; y: [-6, -92, -178][row] * 1.0 - 700 * (1 - come) + 3 * Math.sin(act.time * 7 + row); size: 1.15; kind: index; armL: row === 2 ? 145 + 14 * Math.sin(act.time * 9) : 150; armR: row === 2 ? 145 - 14 * Math.sin(act.time * 9) : 150; joy: 1; step: act.time * 3; tip: 0.5 + 0.5 * Math.sin(act.time * 6 + index) } }
        Repeater { model: 7; Duck { required property int index; readonly property real u: (act.time * 0.09 + index / 7 * 0.36) % 1; x: -760 + 1520 * u; y: 22; size: 1.5; step: act.time * 15 + index; ribbon: M.paints[index] } } }
    // The banner
    Item { x: act.cx; y: act.height * 0.24 - 500 * (1 - act.inn_) - 500 * act.off; rotation: 1.6 * Math.sin(act.time * 2)
        Vec { d: "M-470 -300L-430 -84M470 -300L430 -84"; line: "#fff2d6"; w: 4 }
        Vec { d: "M-560 -58L-470 -44V86L-560 70L-520 6ZM560 -58L470 -44V86L560 70L520 6Z"; a: M.velvet.mid; b: M.velvet.lo; y0: -58; y1: 86 } Vec { d: "M-480 -84Q0 -128 480 -84V72Q0 28 -480 72Z"; a: M.velvet.hi; b: M.velvet.mid; y0: -110; y1: 72 } Vec { d: "M-466 -70Q0 -112 466 -70V58Q0 16 -466 58Z"; line: M.gold; w: 4 }
        Text { x: -width / 2; y: -104; text: "Ta-daaa!"; color: M.cream; style: Text.Outline; styleColor: M.velvet.deep; font { family: "Rye"; pixelSize: 92 } } Text { x: -width / 2; y: 2; text: "Everything is up to date"; color: M.gold; font { family: "Isola Circus"; pixelSize: 32; weight: Font.Bold; letterSpacing: 1 } } }
    // It rains paper
    Repeater { model: 90; Rectangle { required property int index; readonly property real q: (act.time * (0.22 + 0.16 * act.rnd(index)) + act.rnd(index + 50)) % 1; x: act.width * act.rnd(index + 9) + 46 * Math.sin(q * 11 + index); y: -30 + (act.height + 60) * q; width: index % 3 ? 8 : 13; height: index % 3 ? 15 : 7; rotation: 500 * q * (index % 2 ? 1 : -1); transform: Scale { origin.y: 7; yScale: Math.cos(act.time * 7 + index) } color: M.paints[index % 8]; opacity: act.during(0.10, 0.99, 0.08); antialiasing: true } }
}

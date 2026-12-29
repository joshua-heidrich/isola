// To another workspace: the whole troupe moves.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property int way: 1
    ms: 2300
    readonly property real time: t * ms / 1000
    readonly property real ground: height - 16
    function place(off) { const k = -260 + (width + 2100) * (t * 0.86 + 0.14 * t * t) - off; return way > 0 ? k : width - k; }
    // Streamers behind it all
    Repeater { model: 26; Rectangle { required property int index; readonly property real late: 0.6 * act.rnd(index); readonly property real q: act.span(late, late + 0.4); visible: q > 0 && q < 1; x: act.place(500 * act.rnd(index + 4) + 100); y: act.ground - 380 * act.out(Math.min(1, q * 2.4)) + 330 * q * q - 40; width: 9; height: 15; rotation: 800 * q; color: M.paints[index % 8]; transform: Scale { yScale: Math.cos(q * 24 + index) } } }
    Jumbo { x: act.place(1130); y: act.ground - 3; size: 1.75; dir: act.way; step: act.time * 9; up: 0.5 + 0.5 * Math.sin(act.time * 5) }
    // Water from the trunk
    Repeater { model: 12; Vec { required property int index; readonly property real q: (act.time * 2.4 + index / 12) % 1; x: act.place(1130) + act.way * (260 + 170 * q); y: act.ground - 250 - 130 * q + 330 * q * q; d: "M0 -8C4 -2 5 1 5 3A5 5 0 0 1 -5 3C-5 1 -4 -2 0 -8Z"; a: "#c8f0ff"; b: "#4ab0f0"; y0: -8; y1: 8; opacity: (0.5 + 0.5 * Math.sin(act.time * 5)) * (1 - q) } }
    Repeater { model: 5; Duck { required property int index; x: act.place(1400 + index * 74); y: act.ground; size: 1.7; dir: act.way; step: act.time * 17 + index; ribbon: M.paints[index + 1] } }
    // On stilts
    Item { x: act.place(760); y: act.ground; readonly property real a: act.time * 8
        Vec { d: "M" + (-14 + 26 * Math.sin(parent.a)) * act.way + " 0L-8 -190M" + (14 - 26 * Math.sin(parent.a)) * act.way + " 0L8 -190"; line: "#e8b060"; w: 9 } Vec { d: "M" + (-14 + 26 * Math.sin(parent.a)) * act.way + " 0L-8 -190M" + (14 - 26 * Math.sin(parent.a)) * act.way + " 0L8 -190"; line: M.red; w: 9; dash: [1, 2] }
        Clown { y: -168 + 5 * Math.sin(parent.a * 2); size: 1.35; kind: 2; dir: act.way; armL: 95 + 14 * Math.sin(parent.a); armR: 95 - 14 * Math.sin(parent.a); joy: 1; step: parent.a; rotation: 5 * Math.sin(parent.a) } }
    Item { x: act.place(440); y: act.ground - 40; rotation: 7 * Math.sin(act.time * 6); Bear { scale: 1.6; dir: act.way; turn: act.time * 13; joy: 1 } }
    // The master with his drum
    Item { x: act.place(130); y: act.ground; readonly property real beat: Math.abs(Math.sin(act.time * 11))
        Clown { size: 1.6; kind: 0; dir: act.way; step: act.time * 12; walk: 1; armL: 60 + 50 * parent.beat; armR: 60 + 50 * Math.abs(Math.cos(act.time * 11)); joy: 0.8 }
        Item { y: -62 - 3 * parent.beat; x: 26 * act.way; Rectangle { x: -44; y: -40; width: 88; height: 80; radius: 40; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fffaf0" } GradientStop { position: 1; color: "#e0c8a0" } } border { width: 9; color: M.red } } Vec { d: M.star(22, 0.45); a: M.gold; b: M.orange; y0: -22; y1: 18 } } }
}

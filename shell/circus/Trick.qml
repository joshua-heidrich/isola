// A window out of a hat.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 2400
    readonly property real time: t * ms / 1000
    readonly property real cx: at.x + at.width / 2
    readonly property real big: Math.max(1.5, Math.min(3, at.width / 330))       // of the hat, 150 wide
    readonly property real foot: Math.min(height - 40, at.y + at.height + 30)
    readonly property real brim: foot - 110 * big * drop
    readonly property real drop: back(span(0, 0.14)) * (1 - inn(span(0.88, 1)))
    readonly property real tap: 0.36
    readonly property real rise: back(span(tap, 0.66))
    Wall { visible: act.t < 0.7; scene: act.scene; x: act.at.x; y: act.at.y; width: act.at.width; height: act.at.height }
    // Light out of the hat
    Vec { visible: act.t > act.tap; x: act.cx; y: act.brim; d: "M" + -60 * act.big + " 0L" + -act.at.width * 0.7 + " " + -act.at.height * 1.1 + "H" + act.at.width * 0.7 + "L" + 60 * act.big + " 0Z"; a: "#00fff0a0"; b: "#c0fff0a0"; y0: -act.at.height * 1.0; y1: 0; opacity: act.during(act.tap, 0.92, 0.12) }
    // The window grows out of it
    Item { visible: act.t > act.tap && act.t < 0.90; opacity: 1 - act.span(0.76, 0.90)
        readonly property real k: Math.max(0.02, act.rise)
        readonly property real slim: Math.min(1.04, 0.14 + 0.86 * act.back(act.span(act.tap + 0.10, 0.70)))
        Bunting { readonly property real h: act.at.height * Math.min(1.05, parent.k); width: act.at.width * parent.slim; height: h; x: act.cx - width / 2; y: act.brim + (act.at.y + act.at.height - act.brim) * Math.min(1, act.span(act.tap, 0.62)) - h; paint: M.purple; time: act.time } }
    // Hat, wand
    Item { x: act.cx; y: act.brim; scale: act.big; rotation: 3 * Math.sin(act.time * 40) * act.during(0.2, act.tap, 0.05) - 2 * Math.sin(act.time * 22) * act.during(act.tap, 0.7, 0.1)
        Vec { d: "M-58 0L-48 108Q0 122 48 108L58 0Z"; a: "#4c4070"; b: "#130c24"; y0: 0; y1: 116 } Vec { d: "M-58 0L-48 108L-30 113L-38 0Z"; a: "#28ffffff" } Vec { d: "M-56.6 16L-54.6 38Q0 50 54.6 38L56.6 16Q0 28 -56.6 16Z"; a: M.velvet.hi; b: M.velvet.mid; y0: 14; y1: 46 }
        Vec { x: 0; y: 33; d: M.star(13, 0.45); a: M.gold; b: M.orange; y0: -13; y1: 11 }
        Vec { d: "M-76 0A76 17 0 0 0 76 0A76 17 0 0 1 -76 0Z"; a: "#7466a0"; b: "#2c2248"; y0: 0; y1: 17 } Vec { d: "M-76 0A76 17 0 0 0 76 0L56 0A56 9 0 0 1 -56 0Z"; a: "#6a5c94"; b: "#2c2248"; y0: 0; y1: 17 } }
    Item { readonly property real k: act.back(act.span(0.08, 0.24)) * (1 - act.inn(act.span(0.62, 0.78))); id: wand; x: act.cx + 330 - 210 * k + 120 * (1 - k); y: act.brim - 190 + 40 * (1 - k); rotation: 40 - 46 * act.during(0.24, act.tap, 0.05) * Math.abs(Math.sin(act.time * 11)) - (act.t > act.tap && act.t < 0.5 ? 60 * (1 - act.span(act.tap, 0.5)) : 0); opacity: Math.min(1, 3 * k); scale: 1.5
        Vec { d: "M26 -10C44 -30 70 -34 96 -36V6C74 10 52 14 34 12Z"; a: "#34285a"; b: "#120a26"; y0: -36; y1: 14 } Vec { d: "M20 -9H34V13H20Z"; a: "white"; b: "#c8d4ec"; y0: -9; y1: 13 }
        Vec { d: "M8 2L-104 2"; line: "#171024"; w: 8 } Vec { d: "M-84 2H-104"; line: "white"; w: 8 } Rectangle { x: -4; y: -11; width: 26; height: 25; radius: 12; color: "white"; antialiasing: true; border { width: 1; color: "#b8a8b8" } }
        Item { x: -106; y: 2; Glow { r: 60; color: "#fff0a0"; core: 0.8 } Vec { rotation: act.time * 300; d: M.star(18, 0.3, 6); a: "#fffbe0" } } }
    Repeater { model: 44; Vec { required property int index; readonly property real late: act.tap + 0.24 * act.rnd(index); readonly property real q: act.span(late, late + 0.34); readonly property real th: -1.57 + (act.rnd(index + 50) - 0.5) * 2.2; readonly property real far: (200 + act.at.height * act.rnd(index + 99)) * act.out(q); visible: q > 0 && q < 1; x: act.cx + Math.cos(th) * far; y: act.brim + Math.sin(th) * far + 200 * q * q; rotation: 400 * q; d: M.star(7 + 12 * act.rnd(index + 7), 0.42, index % 2 ? 4 : 5); a: ["#fff6c0", "#ffd84d", "#ff9ad0", "#9ae4ff"][index % 4]; opacity: 1 - q } }
    // Rabbits, one to each side, and a dove or two
    Repeater { model: 2; Bunny { required property int index; readonly property int s: index ? 1 : -1; readonly property real q: act.span(0.44 + 0.05 * index, 0.92); visible: q > 0 && q < 1; x: act.cx + s * (50 * act.big + 460 * q); y: act.brim + 34 - 210 * Math.abs(Math.sin(q * 7.6)) * (1 - 0.5 * q); scale: 2.6; rotation: s * 12; ear: 12 * Math.sin(act.time * 14); opacity: Math.min(1, 6 * (1 - q)) } }
    Repeater { model: 4; Item { required property int index; readonly property int s: index % 2 ? 1 : -1; readonly property real q: act.span(0.42 + 0.03 * index, 1); visible: q > 0 && q < 1; x: act.cx + s * (40 + (300 + 130 * index) * q); y: act.brim - 80 - (420 + 90 * index) * act.out(q); scale: 1.7; opacity: Math.min(1, 4 * (1 - q)); transform: Scale { xScale: s }
        readonly property real flap: Math.sin(act.time * 26 + index * 2)
        Vec { d: "M-14 2C-8 -6 6 -8 14 -6C16 -11 24 -11 24 -5L29 -3L23 -1C20 7 4 10 -10 6L-26 9L-20 3Z"; a: "white"; b: "#c8d2e8"; y0: -10; y1: 9 } Vec { d: "M-6 -2C-10 " + (-10 - 14 * parent.flap) + " -2 " + (-20 - 18 * parent.flap) + " 8 " + (-18 - 20 * parent.flap) + "C6 -10 8 -6 8 -2Z"; a: "#ffffff"; b: "#dbe3f2"; y0: -30; y1: 0 } Rectangle { x: 18; y: -7; width: 2.4; height: 2.4; radius: 1.2; color: "#20120a" } } }
}

// A window is sawn in half. Both halves wave.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 2500
    readonly property real time: t * ms / 1000
    readonly property real cx: at.x + at.width / 2
    readonly property real cut: span(0.12, 0.54)
    readonly property real part: back(span(0.56, 0.70))
    readonly property real drop: inn(span(0.76, 1))
    readonly property real saw: Math.sin(cut * 44)
    Repeater { model: 2; Item { id: half; required property int index; readonly property int s: index ? 1 : -1; clip: false
        x: act.cx + s * 60 * act.part + s * 160 * act.drop; y: act.at.y + (act.height - act.at.y + 200) * act.drop; rotation: s * (4 * act.part + 24 * act.drop) + 0.5 * act.saw * (act.cut > 0 && act.cut < 1 ? 1 : 0); opacity: act.span(0, 0.05)
        Item { x: half.s > 0 ? 0 : -act.at.width / 2; width: act.at.width / 2; height: act.at.height; clip: true
            Bunting { x: half.s > 0 ? -act.at.width / 2 : 0; width: act.at.width; height: act.at.height; paint: M.purple; time: 0.4 }
            Vec { readonly property int n: Math.ceil(act.at.height / 26); x: half.s > 0 ? 0 : act.at.width / 2; d: { let p = "M0 0"; for (let i = 0; i <= n; i++) p += "L" + (half.s * (i % 2 ? 12 : 2)) + " " + i * 26; return p + "L0 " + n * 26 + "Z"; } a: "#f0c890"; visible: act.t > 0.54 } }
        // Hands and feet stick out
        Item { x: half.s * (act.at.width / 2 + 4); y: act.at.height * 0.5; rotation: half.s * 26 * Math.sin(act.time * 14) * act.during(0.60, 0.98, 0.04)
            Vec { d: "M0 0H" + 46 * half.s; line: half.index ? "#fff2d6" : "#3f8fe8"; w: 24 } Rectangle { visible: !half.index; x: -74; y: -20; width: 38; height: 38; radius: 19; color: "white"; antialiasing: true; border { width: 1.6; color: "#b8a8b8" } }
            Vec { visible: half.index; x: 46; d: "M-4 14C-6 -26 4 -46 16 -44C30 -40 20 -14 24 14Z"; a: "#ff5a4a"; b: "#9a1024"; y0: -44; y1: 14 } } } }
    // The saw
    Item { visible: act.t < 0.60; x: act.cx + 120 * act.saw * (act.cut > 0 && act.cut < 1 ? 1 : 0) + 900 * (1 - act.out(act.span(0, 0.12))); y: act.at.y - 26 + (act.at.height + 30) * act.cut; opacity: 1 - act.span(0.55, 0.60)
        readonly property real l: Math.max(260, act.at.width * 0.36); id: blade
        Vec { readonly property int n: Math.round(2 * blade.l / 22); d: { let p = "M" + -blade.l + " -46L" + blade.l + " -70V0"; for (let i = 0; i <= n; i++) p += "L" + (blade.l - i * 22) + " 0L" + (blade.l - i * 22 - 11) + " 18"; return p + "L" + -blade.l + " 0Z"; } a: "#f4f8ff"; b: "#8a98b4"; y0: -60; y1: 18 }
        Vec { d: "M" + -blade.l * 0.9 + " -36L" + blade.l * 0.92 + " -56"; line: "#a0ffffff"; w: 4 } Item { x: blade.l; y: -34; Vec { d: "M-6 -50C40 -58 76 -40 76 0C76 34 44 46 -6 42ZM14 -26C40 -30 50 -18 50 0C50 14 36 20 14 18Z"; a: "#e0903c"; b: "#7a3c10"; y0: -54; y1: 44 }
            Rectangle { x: 44; y: -24; width: 46; height: 44; radius: 22; color: "white"; antialiasing: true; border { width: 1.6; color: "#b8a8b8" } } Vec { d: "M84 -2L" + 260 + " 30"; line: "#34285a"; w: 40 } Vec { d: "M88 -1L100 1"; line: "white"; w: 46 } } }
    // Sawdust
    Repeater { model: 40; Rectangle { required property int index; readonly property real late: 0.13 + 0.40 * act.rnd(index); readonly property real q: act.span(late, late + 0.24); readonly property int s: index % 2 ? 1 : -1; visible: q > 0 && q < 1; x: act.cx + s * (20 + 190 * act.rnd(index + 9) * q); y: act.at.y + act.at.height * (late - 0.12) / 0.42 - 120 * q * act.rnd(index + 3) + 380 * q * q; width: 5 + 7 * act.rnd(index + 30); height: width * 0.6; rotation: 700 * q; color: index % 3 ? "#f0c890" : "#c98d4a"; opacity: 1 - q } }
    Item { x: act.cx; y: act.at.y + act.at.height * 0.34; visible: act.t > 0.56 && act.t < 0.80; readonly property real q: act.span(0.56, 0.80); scale: act.back(Math.min(1, q * 4)); rotation: -7; opacity: Math.min(1, 4 * (1 - q)); Text { x: -width / 2; y: -height / 2; text: "TA-DAA!"; color: M.gold; style: Text.Outline; styleColor: M.velvet.lo; font { family: "Rye"; pixelSize: 92 } } }
    Confetti { x: act.cx; y: act.at.y + act.at.height * 0.4; n: 60; from: -180; to: 0; reach: 620; p: act.span(0.56, 1) }
}

// News: a box under the bell, and what is in it hits the bell.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property point to
    ms: 2500
    readonly property real time: t * ms / 1000
    readonly property real hit: 0.40
    readonly property real y0: to.y + 320
    readonly property real fall: bounce(span(0, 0.22))
    readonly property real reach: t < hit ? inn(span(0.32, hit)) : Math.max(0, 1 - out(span(hit + 0.08, 0.72)) + 0.12 * Math.sin(span(hit, 0.72) * 40) * (1 - span(hit, 0.72)))
    readonly property real bye: span(0.84, 1)
    readonly property real long: (y0 - 46 - to.y - 62) * reach
    Item { x: act.to.x; y: act.y0 - 700 * (1 - act.fall); opacity: 1 - act.bye; rotation: 5 * Math.sin(act.time * 40) * act.during(0.22, act.hit, 0.03)
        // Spring and glove
        Item { visible: act.reach > 0.01; y: -46
            Vec { d: { let p = "M0 0"; for (let i = 1; i <= 16; i++) p += "L" + (i % 2 ? 19 : -19) + " " + (-act.long * i / 16).toFixed(1); return p; } line: "#5a6478"; w: 8 } Vec { d: { let p = "M0 0"; for (let i = 1; i <= 16; i++) p += "L" + (i % 2 ? 19 : -19) + " " + (-act.long * i / 16).toFixed(1); return p; } line: "#eef2fa"; w: 5 }
            Item { y: -act.long; Rectangle { x: -21; y: -12; width: 42; height: 18; radius: 5; color: "white"; antialiasing: true; border { width: 2; color: "#c8b8b8" } }
                Vec { d: "M-26 -14C-40 -30 -38 -64 -12 -70C16 -76 38 -62 36 -38C35 -26 30 -18 24 -12Z"; a: "#ff6a5a"; b: "#a80f2a"; y0: -72; y1: -12 } Vec { d: "M-26 -22C-44 -26 -46 -46 -32 -48C-20 -50 -14 -38 -18 -28Z"; a: "#ff7a6a"; b: "#b8142e"; y0: -48; y1: -22 } Vec { d: "M-12 -60Q8 -66 22 -56"; line: "#a0ffffff"; w: 5 } } }
        // Lid, box
        Item { x: -44; y: -48; rotation: -118 * act.back(act.span(0.32, 0.39)); Rectangle { x: -4; y: -12; width: 96; height: 14; radius: 4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.hi } GradientStop { position: 1; color: M.brass.mid } } } }
        Rectangle { x: -44; y: -48; width: 88; height: 74; radius: 5; antialiasing: true; clip: true; gradient: Gradient { GradientStop { position: 0; color: "#8a56e8" } GradientStop { position: 1; color: "#43208c" } } border { width: 3; color: M.brass.lit }
            Repeater { model: 5; Rectangle { required property int index; x: 4 + index * 18; y: 3; width: 8; height: 68; color: "#38ffffff" } } } Vec { y: -11; rotation: act.time * 60; d: M.star(22, 0.45); a: M.gold; b: M.orange; y0: -22; y1: 18 }
        Item { x: 46; y: -10; rotation: act.time * 700 * (act.t < 0.33 ? 1 : 0); Vec { d: "M0 0H12V-20"; line: M.brass.lit; w: 5 } Rectangle { x: 6; y: -30; width: 12; height: 12; radius: 6; color: M.red; antialiasing: true } } }
    // The blow
    Item { x: act.to.x; y: act.to.y; readonly property real q: act.span(act.hit, act.hit + 0.26); visible: q > 0 && q < 1
        Vec { scale: 0.5 + 1.5 * act.out(parent.q); rotation: 12; d: M.star(66, 0.6, 12); a: M.gold; b: M.orange; y0: -66; y1: 66; opacity: Math.min(1, 2 * (1 - parent.q)) } Vec { scale: 0.4 + 1.2 * act.out(parent.q); d: M.star(56, 0.55, 10); a: "white"; opacity: Math.min(1, 2 * (1 - parent.q)) }
        Text { x: 70; y: 34 + 14 * parent.q; rotation: 10; scale: act.back(Math.min(1, parent.q * 5)); text: "DING!"; color: M.red; style: Text.Outline; styleColor: "white"; opacity: Math.min(1, 3 * (1 - parent.q)); font { family: "Rye"; pixelSize: 58 } } }
    Repeater { model: 12; Vec { required property int index; readonly property real q: act.span(act.hit, act.hit + 0.36); readonly property real th: index * 0.524; visible: q > 0 && q < 1; x: act.to.x + Math.cos(th) * 190 * act.out(q); y: act.to.y + Math.sin(th) * 150 * act.out(q) + 160 * q * q; rotation: 400 * q; d: M.star(12, 0.45); a: M.paints[index % 8]; opacity: 1 - q } }
}

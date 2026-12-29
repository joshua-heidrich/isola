// A window is hit by a very large hammer.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 1900
    readonly property real time: t * ms / 1000
    readonly property real hit: 0.30
    readonly property real flat: t < hit ? 0 : out(span(hit, hit + 0.06))
    readonly property real wob: Math.sin(span(hit + 0.06, 0.72) * 25) * (1 - span(hit + 0.06, 0.72))
    readonly property real cx: at.x + at.width / 2
    readonly property real floor_: at.y + at.height
    readonly property real tall: Math.max(18, at.height * (1 - 0.93 * flat) * (1 + 0.6 * wob * flat))
    // The window, then an accordion of it, sliding off
    Item { x: act.cx; y: act.floor_ + (act.height - act.floor_ + 120) * act.inn(act.span(0.70, 0.96)); rotation: 7 * act.inn(act.span(0.70, 0.96)); opacity: act.span(0, 0.05)
        Bunting { width: act.at.width * (1 + 0.13 * act.flat - 0.05 * act.wob * act.flat); height: act.tall; x: -width / 2; y: -height; paint: "#2f7fe0"; time: act.time }
        // Dizzy
        Repeater { model: 6; Vec { required property int index; readonly property real th: act.time * 6 + index * 1.047; visible: act.t > act.hit + 0.08; x: Math.cos(th) * act.at.width * 0.24; y: -act.tall - 44 + Math.sin(th) * 20; d: M.star(13, 0.45); a: index % 2 ? M.gold : "#ffffff"; opacity: 1 - act.span(0.68, 0.78) } } }
    // The hammer, and who swings it
    Item { x: act.cx + act.at.width * 0.62; y: act.floor_ - 10; readonly property real swing: act.t < act.hit ? -18 - 34 * act.both(act.span(0.04, 0.20)) + 142 * act.inn(act.span(0.20, act.hit)) * 0.0 : 0; opacity: act.during(0, 0.80, 0.05)
        readonly property real turn: act.t < 0.20 ? 26 * act.both(act.span(0.02, 0.20)) : act.t < act.hit ? 26 - 104 * act.inn(act.span(0.20, act.hit)) : -78 + 60 * act.both(act.span(act.hit + 0.14, 0.62))
        readonly property real long: act.at.width * 0.62
        rotation: turn
        Rectangle { x: -13; y: -parent.long - 20; width: 26; height: parent.long + 60; radius: 13; antialiasing: true; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#f0c080" } GradientStop { position: 1; color: "#8a5220" } } }
        Item { y: -parent.long; readonly property real b: Math.min(190, act.at.width * 0.22); id: mallet
            Rectangle { x: -mallet.b; y: -mallet.b * 0.62; width: 2 * mallet.b; height: 1.24 * mallet.b; radius: 26; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ff7a6a" } GradientStop { position: 1; color: "#a01430" } } border { width: 4; color: "#5a0a1c" } }
            Repeater { model: 2; Rectangle { required property int index; x: index ? mallet.b * 0.58 : -mallet.b * 0.86; y: -mallet.b * 0.62; width: mallet.b * 0.28; height: 1.24 * mallet.b; color: M.gold } } Vec { d: M.star(mallet.b * 0.40, 0.45); a: "white" } } }
    Glow { x: act.cx; y: act.at.y + act.at.height * 0.6; r: act.at.width * 0.7; color: "white"; core: act.t > act.hit ? 0.9 * (1 - act.span(act.hit, act.hit + 0.10)) : 0 }
    Item { x: act.cx; y: act.floor_ - 60; visible: act.t > act.hit && act.t < act.hit + 0.30; readonly property real q: act.span(act.hit, act.hit + 0.30); scale: act.back(Math.min(1, q * 4)); rotation: -8; opacity: Math.min(1, 3 * (1 - q))
        Vec { d: M.star(210, 0.68, 14); a: M.gold; b: M.orange; y0: -200; y1: 200 } Vec { scale: 0.8; d: M.star(210, 0.7, 14); a: "white" } Text { x: -width / 2; y: -height / 2; text: ["SPLAT!", "BONK!", "THWACK!"][Math.floor(act.seed * 3)]; color: M.red; font { family: "Rye"; pixelSize: 60 } } }
    Puff { x: act.cx; y: act.floor_; wide: act.at.width / 50; n: 26; r: 90; p: act.span(act.hit, act.hit + 0.34); color: "#fff2d6" }
    // Springs and cogs
    Repeater { model: 16; Item { required property int index; readonly property real q: act.span(act.hit, 0.92); readonly property real th: -0.3 - 2.54 * act.rnd(index); visible: q > 0 && q < 1; x: act.cx + (act.rnd(index + 20) - 0.5) * act.at.width * 0.8 + Math.cos(th) * 700 * q; y: act.floor_ - 20 + Math.sin(th) * (900 + 500 * act.rnd(index + 5)) * q + 1500 * q * q; rotation: 900 * q * (index % 2 ? 1 : -1)
        Vec { visible: index % 2; d: "M-22 0L-16 -9L-8 9L0 -9L8 9L16 -9L22 0"; line: "#dfe6f2"; w: 4 } Vec { visible: !(index % 2); d: M.star(17, 0.7, 9) + "M5 0A5 5 0 1 0 -5 0A5 5 0 1 0 5 0Z"; a: M.brass.lit; b: M.brass.lo; y0: -17; y1: 17 } } }
}

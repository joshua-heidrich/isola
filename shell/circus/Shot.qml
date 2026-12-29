// A window is shot out of a cannon.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 2500
    readonly property int s: at.x + at.width / 2 > width / 2 ? 1 : -1    // it flies towards the middle of the screen
    readonly property real time: t * ms / 1000
    readonly property point mid: Qt.point(at.x + at.width / 2, at.y + at.height / 2)
    readonly property real fire: 0.36
    readonly property real land: 0.72
    readonly property point gun: Qt.point((s > 0 ? 0 : width) + s * (-300 + 600 * out(span(0, 0.18)) - 700 * inn(span(0.80, 1))), height - 96)
    readonly property real fly: span(fire, land)
    readonly property real sit: span(land, land + 0.14)
    Wall { visible: act.t < act.land + 0.02; scene: act.scene; x: act.at.x; y: act.at.y; width: act.at.width; height: act.at.height }
    // The window under way
    Item { visible: act.t >= act.fire && act.t < 0.94
        readonly property real k: 0.10 + 0.90 * act.fly * act.fly
        readonly property real x0: act.gun.x + cannon.mouth.x
        readonly property real y0: act.gun.y + cannon.mouth.y
        x: x0 + (act.mid.x - x0) * act.fly; y: y0 + (act.mid.y - y0) * act.fly - Math.min(420, act.height * 0.42) * 4 * act.fly * (1 - act.fly)
        rotation: act.s * -720 * (1 - act.fly) * (act.fly < 1 ? 1 : 0)
        opacity: 1 - act.span(0.84, 0.94)
        id: shot
        Bunting { readonly property real sq: act.fly < 1 ? 0 : Math.sin(act.sit * Math.PI * 3) * (1 - act.sit) * 0.10; width: act.at.width * shot.k * (1 + sq); height: act.at.height * shot.k * (1 - sq); x: -width / 2; y: -height / 2 + act.at.height * sq / 2; time: act.time; scale: 1; paint: [M.red, "#2f7fe0", "#7a3fd6"][Math.floor(act.seed * 3)] } }
    // Smoke on its way
    Repeater { model: 16; Rectangle { required property int index; readonly property real u: (index + 1) / 17; readonly property real q: act.span(act.fire + (act.land - act.fire) * u, act.fire + (act.land - act.fire) * u + 0.24); readonly property real d: 26 + 60 * u + 40 * q; visible: q > 0 && q < 1; x: shot.x0 + (act.mid.x - shot.x0) * u - d / 2; y: shot.y0 + (act.mid.y - shot.y0) * u - Math.min(420, act.height * 0.42) * 4 * u * (1 - u) - d / 2; width: d; height: d; radius: d / 2; color: "white"; opacity: 0.55 * (1 - q); antialiasing: true } }
    Cannon { id: cannon; x: act.gun.x; y: act.gun.y; dir: act.s; size: 1.5; tilt: 14 + 38 * act.back(act.span(0.10, 0.24)); roll: act.gun.x * 0.9 * act.s; time: act.time; fuse: act.t < act.fire ? Math.max(0, 1 - act.span(0.14, act.fire)) : 0; kick: act.t < act.fire ? 0 : 1 - act.out(act.span(act.fire, act.fire + 0.16)) }
    // Bang
    Item { x: shot.x0; y: shot.y0; visible: act.t >= act.fire && act.t < act.fire + 0.16; readonly property real q: act.span(act.fire, act.fire + 0.16)
        Glow { r: 420; color: "#ffd070"; core: 1 - parent.q } Vec { rotation: 20; scale: 1.2 + 5 * act.out(parent.q); d: M.star(30, 0.55, 11); a: "#ffb02e"; opacity: 1 - parent.q } Vec { scale: 0.8 + 3.4 * act.out(parent.q); d: M.star(30, 0.5, 9); a: "#fff6c8"; opacity: 1 - parent.q }
        Text { x: -width / 2; y: -height / 2 - 30 * parent.q; rotation: -10 * act.s; scale: act.back(Math.min(1, parent.q * 4)); text: "BANG!"; color: M.red; style: Text.Outline; styleColor: "white"; font { family: "Rye"; pixelSize: 74 } opacity: 1 - act.inn(parent.q) } }
    Confetti { x: shot.x0; y: shot.y0; n: 50; p: act.span(act.fire, 0.95); from: act.s > 0 ? -80 : -170; to: act.s > 0 ? -10 : -100; reach: 700 }
    // The clown who lit it holds his ears
    Clown { x: act.gun.x - act.s * 150; y: act.height - 16; size: 1.35; kind: 1; step: act.time * 14; walk: 1 - act.span(0.16, 0.2) + act.span(0.80, 0.84); armL: act.t > 0.2 && act.t < 0.5 ? 150 : 25; armR: act.t > 0.2 && act.t < 0.5 ? 150 : 25; joy: act.t > act.fire ? 1 : 0.2; look: Qt.point(act.s, -0.4) }
    // Landing
    Puff { x: act.mid.x; y: act.at.y + act.at.height; wide: act.at.width / 44; n: 26; p: act.span(act.land, act.land + 0.26); r: 80; color: "#fff2d6" }
    Repeater { model: 10; Vec { required property int index; readonly property real q: act.span(act.land, act.land + 0.24); readonly property real th: index * 0.628; visible: q > 0 && q < 1; x: act.mid.x + Math.cos(th) * act.at.width * (0.5 + 0.18 * act.out(q)); y: act.mid.y + Math.sin(th) * act.at.height * (0.5 + 0.2 * act.out(q)); rotation: 300 * q; d: M.star(20, 0.45); a: index % 2 ? M.gold : "white"; opacity: 1 - q } }
}

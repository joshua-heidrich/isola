// Now and then somebody walks a rope below the bar. It goes well for a while.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property point to
    ms: 11000
    readonly property real time: t * ms / 1000
    readonly property real ry: 236
    readonly property real x0: Math.max(40, to.x - 900)
    readonly property real x1: Math.min(width - 60, x0 + 1100)
    readonly property real slip: 0.56
    readonly property real there: x0 + 70 + (x1 - x0 - 140) * 0.66 * span(0.08, slip)
    readonly property real rig: out(span(0, 0.05)) * (1 - inn(span(0.94, 1)))
    readonly property real fall: span(slip + 0.05, 0.92)
    readonly property real panic: during(slip - 0.05, slip + 0.06, 0.02)
    readonly property real load: t < slip + 0.05 ? 16 : 16 * Math.cos(span(slip + 0.05, 0.75) * 40) * (1 - span(slip + 0.05, 0.75))
    // Posts with platforms, and the rope
    Repeater { model: 2; Item { required property int index; x: index ? act.x1 : act.x0; y: act.ry - 380 * (1 - act.rig)
        Vec { d: "M0 -160V0"; line: "#c98d4a"; w: 7 } Vec { d: "M0 -160V0"; line: M.red; w: 7; dash: [1, 2] } Rectangle { x: -34; y: -3; width: 68; height: 9; radius: 4; antialiasing: true; color: M.gold; border { width: 1.4; color: M.brass.lo } } } }
    Vec { visible: act.rig > 0.9; readonly property real mx: act.t < act.slip + 0.05 ? act.there : (act.x0 + act.x1) / 2; d: "M" + act.x0 + " " + act.ry + "Q" + mx + " " + (act.ry + 2 * act.load) + " " + act.x1 + " " + act.ry; line: "#fff2d6"; w: 3 }
    Clown {
        readonly property real sway: Math.sin(act.time * 3.1) * 7 + act.panic * 24 * Math.sin(act.time * 13)
        x: act.fall > 0 ? act.there + 90 * Math.sin(act.fall * 8) : act.there; y: act.fall > 0 ? act.ry + 14 + (act.height - act.ry + 160) * (act.fall < 0.12 ? 3.2 * act.fall * act.fall * 8 / 8 : 0.046 + (act.fall - 0.12) * 1.08) : act.ry + act.load - 1
        size: 1.25; kind: 0; step: act.time * 6; walk: act.t < act.slip - 0.04 && act.t > 0.08 ? 0.7 : 0; rotation: act.fall > 0 ? 12 * Math.sin(act.fall * 8 + 1.5) : sway; opacity: act.during(0.03, 0.94, 0.02)
        armL: act.panic > 0.3 ? 100 + 60 * Math.sin(act.time * 19) : 88 + sway; armR: act.fall > 0 ? 172 : act.panic > 0.3 ? 100 - 60 * Math.sin(act.time * 19) : 128; joy: act.panic > 0.2 || act.fall > 0 && act.fall < 0.16 ? 0 : act.fall > 0 ? 1 : 0.3; look: act.panic > 0.2 ? Qt.point(0, 1) : Qt.point(0.7, 0); tip: act.fall > 0 && act.fall < 0.2 ? 1 : 0
        // The umbrella: closed until it is needed
        Item { readonly property real o: act.fall > 0 ? act.back(act.span(act.slip + 0.08, act.slip + 0.13)) : act.t < act.slip - 0.05 ? 1 : 0.6; rotation: act.fall > 0 ? 172 : 128
            id: shade
            Vec { d: "M0 6V-64"; line: "#7a4a1a"; w: 3 } Vec { d: "M0 6Q0 14 7 13"; line: "#7a4a1a"; w: 3 }
            Repeater { model: 6; Vec { required property int index; readonly property real w: 13 + 33 * shade.o; readonly property real p0: -w + index * w / 3; readonly property real p1: p0 + w / 3; readonly property real yb: -42 + 10 * (1 - shade.o); d: "M0 -70Q" + p0 * 0.95 + " " + -66 + " " + p0 + " " + yb + "Q" + (p0 + p1) / 2 + " " + (yb - 6) + " " + p1 + " " + yb + "Q" + p1 * 0.95 + " -66 0 -70Z"; a: index % 2 ? "#ffffff" : "#ff5a72"; b: index % 2 ? "#dccfe0" : "#b01838"; y0: -70; y1: -42 } } } }
    Text { visible: act.panic > 0; x: act.there + 60; y: act.ry - 190; rotation: 8; text: "oh no"; color: "white"; style: Text.Outline; styleColor: M.velvet.lo; opacity: act.panic; font { family: "Rye"; pixelSize: 36 } }
}

// Now and then somebody brings what the stores need.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property point to
    property int load: Math.floor(seed * 3)
    ms: 9000
    readonly property real way: 0.62
    readonly property real x0: Math.max(-120, to.x - 1500)
    readonly property real here: x0 + (to.x - 70 - x0) * span(0, way)
    readonly property real foot: 142
    readonly property bool going: t < way || t > 0.80
    readonly property real gone: t > 0.80 ? -(to.x - 70 - x0) * inn(span(0.80, 1)) * 0.6 : 0
    opacity: during(0, 1, 0.05)
    // The path under the bar, only where somebody walks
    Repeater { model: 9; Rectangle { required property int index; readonly property real d: Math.abs(index - 4) / 5; x: act.here + act.gone + (index - 4.5) * 44; y: act.foot - 3; width: 40; height: 7; radius: 3.5; color: "#c9a870"; opacity: 0.75 * (1 - d) } }
    Cart { x: act.here - 20 + act.gone; y: act.foot; size: 1.25; dir: act.t > 0.80 ? -1 : 1; load: act.t < 0.70 ? act.load : 3; turn: act.here * 2.6 + act.gone * -2.6 }
    Folk { x: act.here + (act.t > 0.80 ? -108 : 66) + act.gone; y: act.foot; size: 1.25; dir: act.t > 0.80 ? -1 : 1; kind: Math.floor(act.seed * 60); walk: act.going ? 1 : 0; step: act.t * 78; joy: act.t > 0.70 && act.t < 0.80 ? Math.abs(Math.sin((act.t - 0.70) * 62)) : 0 }
    Sheep { x: act.here - 150 - 26 * Math.sin(act.t * 20) + act.gone * 1.02; y: act.foot + 4; size: 0.95; dir: act.t > 0.82 ? -1 : 1; step: act.going ? act.t * 100 : 0 }
    // Into the store
    Repeater { model: 6; Rectangle { required property int index; readonly property real p: act.span(0.63 + 0.012 * index, 0.70 + 0.012 * index); visible: p > 0 && p < 1; x: act.here - 30 + 10 * (index % 3) + (act.to.x - act.here + 20) * p - 7; y: act.foot - 50 + (act.to.y - act.foot + 50) * p - 60 * Math.sin(Math.PI * p); width: 14; height: 14; radius: act.load === 2 ? 7 : 4; rotation: 300 * p; color: ["#c98f4e", "#ffdc7a", "#ffd24a"][act.load]; border { width: 1.5; color: "#6a4418" } antialiasing: true } }
    Text { readonly property real p: act.span(0.70, 0.90); visible: p > 0 && p < 1; x: act.to.x - width / 2; y: act.to.y + 34 - 6 * act.out(p) + 20; text: "+10"; color: "#ffe9a8"; style: Text.Outline; styleColor: "#3a220a"; opacity: Math.min(1, 3 * (1 - p)); scale: act.back(Math.min(1, 4 * p)); font { family: "Isola Keep"; pixelSize: 34; weight: Font.Bold } }
}

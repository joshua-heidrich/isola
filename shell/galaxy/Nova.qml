// The system is up to date: a star is born, and the fleet salutes.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    ms: 6500
    readonly property point mid: Qt.point(width / 2, height * 0.40)
    readonly property real life: during(0.03, 0.96, 0.05)
    Glow { x: act.mid.x; y: act.mid.y; r: act.height * 0.9 * act.out(act.span(0.03, 0.3)); color: "#6a4aff"; core: 0.5 * act.life }
    Glow { x: act.mid.x; y: act.mid.y; r: act.height * 0.5 * act.out(act.span(0.03, 0.22)); color: "#ff7ac8"; core: 0.55 * act.life }
    Item { x: act.mid.x; y: act.mid.y; opacity: act.life
        Repeater { model: 36; Rectangle { required property int index; readonly property real a: index * 10 + act.t * (index % 2 ? 60 : -45); rotation: a; transformOrigin: Item.Left; x: 0; y: -2; width: (index % 3 ? 380 : 620) * act.back(act.span(0.05, 0.16)) * (0.85 + 0.15 * Math.sin(act.t * 40 + index)); height: index % 3 ? 3 : 6; radius: 3; antialiasing: true; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: index % 2 ? "#00ffb87a" : "#008ac8ff" } } } } }
    Repeater { model: 4; Ring { required property int index; readonly property real p: act.span(0.05 + 0.08 * index, 0.5 + 0.08 * index); readonly property real d: act.width * 1.3 * act.out(p); visible: p > 0 && p < 1; x: act.mid.x; y: act.mid.y; r: d / 2; flat: 0.28; rotation: -10 + 6 * index; w: 36 * (1 - p) + 2; color: ["#ffe0a8", "#ff9ad8", "#9ad0ff", "#c8a8ff"][index]; opacity: 0.8 * (1 - p) } }
    Glow { x: act.mid.x; y: act.mid.y; r: 330; color: "#ffffff"; core: act.life }
    Repeater { model: 90; Rectangle { required property int index; readonly property real a: index * 2.399; readonly property real go: act.out(act.span(0.05, 0.9)); readonly property real far: act.width * 0.55 * go * (0.25 + 0.75 * act.rnd(index)); readonly property real s: 2 + 5 * act.rnd(index + 200); x: act.mid.x + Math.cos(a + 0.5 * go) * far; y: act.mid.y + Math.sin(a + 0.5 * go) * far * 0.7; width: s; height: s; radius: s / 2; color: ["#ffffff", "#ffd98a", "#8fd0ff", "#ff9ad8"][index % 4]; opacity: act.life * (0.5 + 0.5 * Math.sin(act.t * 60 + index)) } }
    // The fleet, in formation
    Repeater { model: 9; Ship { required property int index; readonly property int row: Math.ceil(index / 2); readonly property real p: act.span(0.16, 0.92); x: -400 + (act.width + 1100) * p - row * 210; y: act.height * 0.84 + (index % 2 ? 1 : -1) * row * 66 + 8 * Math.sin(act.t * 30 + index); kind: index === 0 ? 1 : 0; size: index === 0 ? 2.3 : 1.7; time: act.t * 7 + index; burn: 1.8; stripe: ["#ffb84a", "#4aa8f0", "#6fdc8c"][row % 3] } }
    Item { x: act.mid.x; y: act.height * 0.63; opacity: act.during(0.12, 0.94, 0.05); scale: 0.9 + 0.1 * act.out(act.span(0.12, 0.3))
        Text { id: head; x: -width / 2; y: -58; text: "UPGRADE COMPLETE"; color: "#ffffff"; style: Text.Outline; styleColor: "#2a1458"; font { family: "DejaVu Sans Condensed"; pixelSize: 78; bold: true; letterSpacing: 6 } }
        Text { x: -width / 2; y: 46; text: "all systems at the newest level"; color: "#d8ecff"; style: Text.Outline; styleColor: "#2a1458"; font { family: "DejaVu Sans Condensed"; pixelSize: 28; bold: true; letterSpacing: 2 } } }
}

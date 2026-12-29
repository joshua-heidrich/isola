// Now and then a freighter comes in under escort, or a rock hits the shield.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property point to
    property point dome
    readonly property bool rock: seed > 0.55
    ms: rock ? 3200 : 8000
    Item { visible: !act.rock; anchors.fill: parent
        readonly property real x0: Math.max(-300, act.to.x - 1700)
        readonly property real at: x0 + (act.to.x - 150 - x0) * act.both(act.span(0, 0.5)) + (act.width - act.to.x + 700) * act.inn(act.span(0.66, 1))
        id: fleet
        opacity: act.during(0, 1, 0.04)
        Ship { x: fleet.at; y: 170 + 5 * Math.sin(act.t * 30); kind: 2; size: 1.35; time: act.t * 8; burn: act.t > 0.5 && act.t < 0.66 ? 0.25 : 1.2 }
        Repeater { model: 3; Ship { required property int index; x: fleet.at + [-210, 40, -120][index] + 14 * Math.sin(act.t * 24 + index); y: [140, 250, 262][index] + 7 * Math.sin(act.t * 34 + 2 * index); kind: 0; size: 0.95; time: act.t * 8 + index; stripe: "#ffb84a" } }
        Repeater { model: 6; Rectangle { required property int index; readonly property real p: act.span(0.51 + 0.014 * index, 0.60 + 0.014 * index); visible: p > 0 && p < 1; x: fleet.at - 90 + 30 * (index % 4) + (act.to.x - fleet.at + 60) * p - 9; y: 150 + (act.to.y - 150) * act.out(p) - 9; width: 18; height: 18; radius: 3; rotation: 200 * p; color: ["#e0903a", "#4a90d0", "#6fb05a"][index % 3]; border { width: 1.5; color: "#e8f4ff" } antialiasing: true } }
        Text { readonly property real p: act.span(0.60, 0.76); visible: p > 0 && p < 1; x: act.to.x - width / 2; y: act.to.y + 40 + 8 * (1 - act.out(p)); text: "+240"; color: "#a8e4ff"; style: Text.Outline; styleColor: "#04131f"; opacity: Math.min(1, 3 * (1 - p)); scale: act.back(Math.min(1, 4 * p)); font { family: "DejaVu Sans Condensed"; pixelSize: 30; bold: true } } }
    Item { visible: act.rock; anchors.fill: parent; id: shot
        readonly property real hit: 0.42
        readonly property real p: act.span(0, hit)
        readonly property point foe: Qt.point(act.dome.x - 60, act.dome.y + 104)
        Repeater { model: 12; Glow { required property int index; readonly property real q: shot.p - index * 0.022; visible: act.t < shot.hit && q > 0; x: shot.foe.x - 1300 * (1 - q); y: shot.foe.y + 900 * (1 - q) * (1 - 0.3 * q); r: 90 - 6 * index; color: index < 4 ? "#ffd08a" : "#ff6a2a"; core: 0.7 - 0.055 * index } }
        Item { visible: act.t < shot.hit; x: shot.foe.x - 1300 * (1 - shot.p); y: shot.foe.y + 900 * (1 - shot.p) * (1 - 0.3 * shot.p); rotation: 900 * act.t
            Vec { d: "M-30 -14L-12 -32L14 -28L32 -8L28 16L6 32L-20 26L-34 6Z"; a: "#a89a8c"; b: "#463c34"; y0: -32; y1: 32 } Vec { d: "M-14 -12a8 7 0 1 0 14 3a8 7 0 1 0 -14 -3M8 8a5 5 0 1 0 10 0a5 5 0 1 0 -10 0"; a: "#5a4e44" } }
        // The shield: hexagons light up around the blow
        Repeater { model: 61; Vec { required property int index; readonly property int row: Math.floor(index / 11); readonly property real cx: shot.foe.x + (index % 11 - 5) * 46 + (row % 2 ? 23 : 0); readonly property real cy: shot.foe.y + (row - 2.5) * 40 - 20; readonly property real far: Math.hypot(cx - shot.foe.x, cy - shot.foe.y); readonly property real q: act.span(shot.hit + far / 2600, shot.hit + 0.24 + far / 1500)
            x: cx; y: cy; visible: q > 0 && q < 1; d: "M0 -25L22 -12.5V12.5L0 25L-22 12.5V-12.5Z"; line: "#8ae4ff"; w: 3; opacity: (1 - q) * Math.max(0, 1 - far / 300) } }
        Repeater { model: 61; Vec { required property int index; readonly property int row: Math.floor(index / 11); readonly property real cx: shot.foe.x + (index % 11 - 5) * 46 + (row % 2 ? 23 : 0); readonly property real cy: shot.foe.y + (row - 2.5) * 40 - 20; readonly property real far: Math.hypot(cx - shot.foe.x, cy - shot.foe.y); readonly property real q: act.span(shot.hit + far / 2600, shot.hit + 0.16 + far / 1800)
            x: cx; y: cy; visible: q > 0 && q < 1; d: "M0 -25L22 -12.5V12.5L0 25L-22 12.5V-12.5Z"; a: "#5ac8ff"; opacity: 0.5 * (1 - q) * Math.max(0, 1 - far / 240) } }
        Blast { x: shot.foe.x; y: shot.foe.y; r: 90; p: act.span(shot.hit, shot.hit + 0.34) }
        Text { readonly property real p: act.span(shot.hit + 0.06, 0.98); visible: p > 0; x: shot.foe.x - width / 2; y: shot.foe.y + 96; text: "SHIELD HOLDS"; color: "#a8f0c0"; style: Text.Outline; styleColor: "#04131f"; opacity: Math.min(1, 3 * (1 - p)); scale: act.back(Math.min(1, 6 * p)); font { family: "DejaVu Sans Condensed"; pixelSize: 26; bold: true; letterSpacing: 2 } } }
}

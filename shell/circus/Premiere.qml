// A window has its first night: curtain, spotlights, applause.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 2700
    readonly property real time: t * ms / 1000
    readonly property real fall: back(span(0, 0.16))
    readonly property real open_: both(span(0.46, 0.72))
    readonly property real gone: inn(span(0.84, 1))
    readonly property int folds: Math.max(5, Math.round(at.width / 120))
    Wall { visible: act.t < 0.17; scene: act.scene; x: act.at.x; y: act.at.y + act.at.height * Math.min(1, act.fall); width: act.at.width; height: Math.max(0, act.at.height * (1 - act.fall)) }
    Item { x: act.at.x - 14; y: act.at.y - 16; width: act.at.width + 28; height: (act.at.height + 26) * act.fall * (1 - act.gone); clip: true
        Repeater { model: 2; Item { id: half; required property int index; readonly property real w: parent.width / 2 * (1 - 0.93 * act.open_); x: index ? parent.width - w : 0; width: w; height: parent.height
            Repeater { model: act.folds; Rectangle { required property int index; readonly property real sway: 5 * Math.sin(act.time * 7 + index * 0.8) * (1 - act.open_); x: index * half.width / act.folds + sway; width: half.width / act.folds + 6; height: half.height; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.velvet.deep } GradientStop { position: 0.35; color: M.velvet.lit } GradientStop { position: 0.55; color: "#e8405a" } GradientStop { position: 1; color: M.velvet.deep } } } }
            Rectangle { y: parent.height - 24; width: parent.width; height: 12; gradient: Gradient { GradientStop { position: 0; color: M.brass.hi } GradientStop { position: 1; color: M.brass.mid } } } Rectangle { x: half.index ? 0 : parent.width - 9; width: 9; height: parent.height; color: M.brass.lit } } }
        // Spotlights looking for each other
        Repeater { model: 2; Glow { required property int index; readonly property real k: act.both(act.span(0.14, 0.46)); x: parent.width * (0.5 + (index ? 0.36 : -0.36) * Math.cos(k * 4.71) * (1 - k * 0.0)); y: act.at.height * (0.5 + 0.24 * Math.sin(k * 9 + index * 3) * (1 - k)); r: Math.min(act.at.height, act.at.width) * 0.42; color: "#fff6d0"; core: 0.7 * act.during(0.12, 0.62, 0.06) } } }
    // Valance and its lamps
    Item { x: act.at.x - 26; y: act.at.y - 30 - 260 * (1 - act.fall) - 300 * act.gone; width: act.at.width + 52; opacity: act.t < 0.02 ? 0 : 1
        readonly property int n: Math.max(4, Math.round(width / 74)); id: top_
        Repeater { model: top_.n; Rectangle { required property int index; x: index * top_.width / top_.n; y: 8; width: top_.width / top_.n + 1; height: 54 + 3 * Math.sin(act.time * 8 + index); bottomLeftRadius: 34; bottomRightRadius: 34; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: index % 2 ? "#d8b98a" : M.velvet.lo } GradientStop { position: 1; color: index % 2 ? M.cream : M.velvet.hi } } border { width: 3; color: M.brass.lit } } }
        Rectangle { width: parent.width; height: 22; radius: 11; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.hi } GradientStop { position: 1; color: M.brass.lo } } }
        Repeater { model: Math.floor(top_.width / 34); Rectangle { required property int index; readonly property bool lit: (index + Math.floor(act.time * 9)) % 3 !== 0; x: 14 + index * 34; y: 6; width: 10; height: 10; radius: 5; antialiasing: true; color: lit ? "#fffbe0" : "#9a5a18"; border { width: 1; color: "#7a4410" } } } }
    // Two clowns pull the ropes
    Repeater { model: 2; Clown { required property int index; readonly property int s: index ? 1 : -1; readonly property real pull: act.during(0.40, 0.74, 0.05) * (0.5 + 0.5 * Math.sin(act.time * 15)); x: act.at.x + act.at.width / 2 + s * (act.at.width / 2 + 74 + 300 * (1 - act.out(act.span(0.02, 0.18))) + 400 * act.gone); y: Math.min(act.height - 12, act.at.y + act.at.height + 20) + 10 * pull; size: 1.5; dir: s; kind: index ? 2 : 0; step: act.time * 13; walk: act.t < 0.18 || act.t > 0.84 ? 1 : 0; armL: act.t > 0.72 ? 150 : 165 - 90 * pull; armR: act.t > 0.72 ? 150 : 24; joy: act.t > 0.6 ? 1 : 0.3; look: Qt.point(-0.8, -0.5) } }
    Confetti { x: act.at.x; y: act.at.y + act.at.height; n: 60; p: act.span(0.58, 1); from: -85; to: -25; reach: act.at.height * 1.1 } Confetti { x: act.at.x + act.at.width; y: act.at.y + act.at.height; n: 60; salt: 300; p: act.span(0.58, 1); from: -155; to: -95; reach: act.at.height * 1.1 }
}

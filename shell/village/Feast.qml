// The system is up to date: a new age, with fireworks.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    ms: 6500
    readonly property var tones: ["#ffd46a", "#ff7a5a", "#8fd0ff", "#a8e07a", "#ffb0e0"]
    Repeater { model: 16; Rocket { required property int index; x: act.width * (0.08 + 0.84 * act.rnd(index)); y: act.height * (0.16 + 0.34 * act.rnd(index + 40)); climb: act.height * 0.7; r: 170 + 130 * act.rnd(index + 80); color: act.tones[index % 5]; other: act.tones[(index + 2) % 5]; p: act.span(0.04 + 0.045 * index, 0.26 + 0.045 * index) } }
    Item { x: act.width / 2; y: act.height * 0.40; scale: act.back(act.span(0.06, 0.13)) * (1 + 0.01 * Math.sin(act.t * 40)); opacity: act.during(0.05, 0.96, 0.04)
        readonly property real w: 90 + 480 * act.out(act.span(0.09, 0.2))
        id: scroll
        Rectangle { x: -scroll.w; y: -96; width: 2 * scroll.w; height: 192; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.page.hi } GradientStop { position: 0.5; color: M.page.lit } GradientStop { position: 1; color: M.page.mid } } border { width: 2; color: M.page.lo } }
        Rectangle { x: -scroll.w + 14; y: -82; width: 2 * scroll.w - 28; height: 164; color: "transparent"; border { width: 2; color: "#c08a3a" } }
        Item { clip: true; x: -scroll.w + 20; y: -90; width: 2 * scroll.w - 40; height: 180
            Text { x: parent.width / 2 - width / 2; y: 26; text: "A New Age"; color: M.page.ink; font { family: "Isola Keep"; pixelSize: 84; weight: Font.Bold } }
            Text { x: parent.width / 2 - width / 2; y: 122; text: "The realm is up to date"; color: "#7a4e18"; font { family: "Isola Keep Text"; pixelSize: 30 } } }
        Repeater { model: 2; Item { required property int index; x: (index ? 1 : -1) * scroll.w
            Rectangle { x: -17; y: -116; width: 34; height: 232; radius: 17; antialiasing: true; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.page.lo } GradientStop { position: 0.35; color: M.page.hi } GradientStop { position: 1; color: M.page.lo } } }
            Repeater { model: 2; Rectangle { required property int index; x: -11; y: index ? 112 : -134; width: 22; height: 22; radius: 11; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.lo } } } } } } }
    Repeater { model: 9
        Folk { required property int index; x: act.width * (index + 0.5) / 9 + 40 * Math.sin(act.t * 30 + index); y: act.height - 8 + 160 * (1 - act.out(act.span(0.02 * index, 0.02 * index + 0.06))) + 160 * act.inn(act.span(0.94, 1)); size: 2.1; kind: index; dir: index % 2 ? 1 : -1; step: act.t * 90 + index; joy: 0.4 + 0.6 * Math.abs(Math.sin(act.t * 45 + index * 1.4)); tool: index % 3 === 0 ? "torch" : index % 3 === 1 ? "flag" : "" } }
}

// To another workspace: the riders go ahead, a sheep has got among them.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property int way: 1
    ms: 1750
    readonly property real big: Math.max(1.5, scene.height / 760)
    Repeater { model: 7
        Item { id: one; required property int index
            readonly property real lane: [0, 26, 9, 34, 14, 30, 20][index]
            readonly property real p: act.t * 1.55 - 0.085 * index
            z: lane
            x: (act.way > 0 ? 0 : act.scene.width) + act.way * (-320 + (act.scene.width + 700) * p); y: act.scene.height - 46 + lane
            Rider { visible: one.index < 6; size: act.big; dir: act.way; kind: one.index; step: act.t * act.ms / 1000 * 15 + one.index * 1.3 }
            Sheep { visible: one.index === 6; size: act.big * 1.15; dir: act.way; step: act.t * act.ms / 1000 * 26 }
            Repeater { model: 5
                Rectangle { required property int index; readonly property real q: (act.t * act.ms / 1000 * 2.4 + index / 5) % 1
                    width: (20 + 74 * q) * act.big / 1.6; height: width; radius: width / 2; antialiasing: true; x: -act.way * (70 + 190 * q) * act.big / 1.6 - width / 2; y: -0.62 * width - 12 * q; opacity: 0.62 * (1 - q); gradient: Gradient { GradientStop { position: 0; color: "#e8dab6" } GradientStop { position: 1; color: "#a8946a" } } } } } }
}

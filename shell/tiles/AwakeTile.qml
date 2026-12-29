// Stay awake: off, a moon with its stars; on, a steaming cup.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property bool on: false
    width: 60
    property real cup: on ? 1 : 0
    Behavior on cup { Spring { kind: "smooth" } }
    property real steam: 0
    NumberAnimation on steam { running: tile.on && tile.live > 0.01; from: 0; to: 1; duration: 2200; loops: Animation.Infinite }
    // ---- Night ----
    Layer {
        depth: -0.5
        opacity: 1 - tile.cup
        Repeater { model: [[11, 13, 2.1], [49, 11, 1.7], [8, 30, 1.3], [48, 41, 1.6], [41, 21, 2.3], [53, 27, 1.1], [15, 43, 1.2]]
            Vec { id: star; required property var modelData; required property int index
                x: modelData[0]; y: modelData[1]
                readonly property real r: modelData[2] * 1.9
                d: "M0 " + -r + "Q" + r * 0.16 + " " + -r * 0.16 + " " + r + " 0Q" + r * 0.16 + " " + r * 0.16 + " 0 " + r + "Q" + -r * 0.16 + " " + r * 0.16 + " " + -r + " 0Q" + -r * 0.16 + " " + -r * 0.16 + " 0 " + -r + "Z"
                a: tile.t.glow; opacity: 0.75
                SequentialAnimation on scale { running: !tile.on && tile.live > 0.3; loops: Animation.Infinite; onStopped: star.scale = 1
                    PauseAnimation { duration: star.index * 130 } NumberAnimation { to: 1.7; duration: 420; easing.type: Easing.InOutSine } NumberAnimation { to: 0.7; duration: 420; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 300 } } } }
    }
    Layer {
        depth: 0.6
        opacity: 1 - tile.cup
        Item { width: 60; height: 52; y: 34 * tile.cup; rotation: -10 * tile.live
            Vec { d: "M37.5 36.4A15.5 15.5 0 1 1 28.6 9.6A12.6 12.6 0 0 0 37.5 36.4Z"; x: 3.5; y: 1; a: tile.t.glow; b: tile.t.mid; y0: 9; y1: 42 }
            Repeater { model: [[21.4, 19.5, 1.9], [20.2, 27, 1.2], [25.5, 32, 1.6]]
                Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 2 * modelData[2]; height: width; radius: width / 2; color: tile.t.mid; opacity: 0.45 } } }
    }
    // ---- Cup ----
    Layer {
        depth: 0.3
        opacity: tile.cup
        Repeater { model: 3
            Vec { required property int index
                readonly property real p: (tile.steam + index / 3) % 1
                x: 20 + index * 7.5; y: 19 - (tile.live > 0.01 ? 9 * p : 2)
                d: "M0 0C-3.5 -4 3.5 -7 0 -11"; line: tile.t.glow; w: 2.2; opacity: tile.live > 0.01 ? Math.sin(Math.PI * p) * 0.9 : 0.55 } }
    }
    Layer {
        depth: 0.7
        Item { width: 60; height: 52; y: 34 * (1 - tile.cup)
            Vec { d: "M42 25.5H45a5.5 5.5 0 0 1 0 11H41"; line: tile.t.hi; w: 3.4 }
            Vec { d: "M12.5 21H42.5V32a11 11 0 0 1 -11 11H23.5a11 11 0 0 1 -11 -11Z"; a: tile.t.hi; b: tile.t.lo; y0: 21; y1: 43 }
            Rectangle { x: 12.5; y: 19.6; width: 30; height: 4.4; radius: 2.2; color: tile.t.glow }
            Rectangle { x: 14.5; y: 20.6; width: 26; height: 2.4; radius: 1.2; color: tile.t.deep }
            Rectangle { x: 15.5; y: 26; width: 2; height: 9; radius: 1; color: "white"; opacity: 0.3 }
            Rectangle { x: 9; y: 45; width: 37; height: 3; radius: 1.5; color: tile.t.mid } }
    }
}

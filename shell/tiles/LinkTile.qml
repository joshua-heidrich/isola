// The way to the internet: a socket with gold contacts and its two lights, or
// the waves of the wifi. Awake, traffic blinks and the waves go out.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property string kind: "ethernet"     // ethernet | wifi | none
    width: 58
    property real beat: 0
    NumberAnimation on beat { running: tile.live > 0.01; from: 0; to: 6; duration: 1500; loops: Animation.Infinite; onStopped: tile.beat = 0 }
    Layer {
        visible: tile.kind === "ethernet"
        depth: 0.4
        Vec { d: "M13 6H45a4.5 4.5 0 0 1 4.5 4.5V41.5a4.5 4.5 0 0 1 -4.5 4.5H13a4.5 4.5 0 0 1 -4.5 -4.5V10.5a4.5 4.5 0 0 1 4.5 -4.5Z"; a: tile.t.mid; b: tile.t.lo; y0: 6; y1: 46 }
        Rectangle { x: 12; y: 6; width: 34; height: 1.2; radius: 0.6; color: tile.t.hi }
        Vec { d: "M15 17H21V12.5H37V17H43a1.5 1.5 0 0 1 1.5 1.5V40a1.5 1.5 0 0 1 -1.5 1.5H15a1.5 1.5 0 0 1 -1.5 -1.5V18.5a1.5 1.5 0 0 1 1.5 -1.5Z"; a: tile.t.deep; b: tile.t.bottom; y0: 12; y1: 42 }
        Repeater { model: 8
            Rectangle { required property int index; x: 16.3 + index * 3.3; y: 29; width: 2; height: 12.5; radius: 0.6
                gradient: Gradient { GradientStop { position: 0; color: tile.t.glow } GradientStop { position: 1; color: tile.t.hi } } } }
        Repeater { model: 2
            Rectangle { required property int index; x: index ? 41 : 12.5; y: 9.8; width: 4.5; height: 3.6; radius: 1.2
                color: tile.t.glow; opacity: tile.live < 0.01 ? 0.9 : (Math.floor(tile.beat * 2 + index * 1.4) % (index ? 2 : 3)) ? 1 : 0.25 } }
    }
    Layer {
        visible: tile.kind !== "ethernet"
        depth: 0.4
        Repeater { model: [["M22.6 34.5a9 9 0 0 1 12.8 0", 0], ["M15.6 27.2a19 19 0 0 1 26.8 0", 1], ["M8.6 20a29 29 0 0 1 40.8 0", 2]]
            Vec { required property var modelData; d: modelData[0]; w: 5; line: tile.kind === "none" ? tile.t.lo : Qt.tint(tile.t.hi, Tones.alpha(tile.t.ink, tile.live * Math.max(0, 1 - Math.abs(tile.beat % 3 - modelData[1])))) } }
        Rectangle { x: 25; y: 38; width: 8; height: 8; radius: 4; color: tile.t.glow }
    }
}

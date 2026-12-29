// Capture: a lens with a real iris. It closes under the pointer and snaps
// open again; red while a recording runs.
import QtQuick
import "../theme"
import Quickshell.Widgets
import "Tones.js" as Tones
Tile {
    id: tile
    property bool recording: false
    property bool pending: false         // about to start
    property string time: ""
    width: recording ? 74 + clock.implicitWidth : 60
    Behavior on width { Spring { kind: "snappy" } }
    readonly property real stop: recording ? live : 0
    property real iris: 7.4
    onHoveredChanged: if (hovered) shot.restart()
    SequentialAnimation { id: shot
        NumberAnimation { target: tile; property: "iris"; to: 0.4; duration: 260; easing.type: Easing.InCubic }
        PauseAnimation { duration: 70 }
        Spring { target: tile; property: "iris"; to: 7.4; kind: "pop" } }
    Layer {
        depth: 0.3
        Rectangle { x: 7; y: 3; width: 46; height: 46; radius: 23; gradient: Gradient { GradientStop { position: 0; color: tile.t.hi } GradientStop { position: 1; color: tile.t.lo } } }
        // Grip of the ring
        Repeater { model: 24; Item { required property int index; x: 30; y: 26; rotation: index * 15 + 30 * tile.live
            Rectangle { x: -0.7; y: -22; width: 1.4; height: 3; radius: 0.7; color: tile.t.lo } } }
        Rectangle { x: 12; y: 8; width: 36; height: 36; radius: 18; gradient: Gradient { GradientStop { position: 0; color: tile.t.deep } GradientStop { position: 1; color: tile.t.lo } } }
    }
    Layer {
        depth: 0.7
        ClippingRectangle {
            x: 14.5; y: 10.5; width: 31; height: 31; radius: 15.5; color: tile.t.glow
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: tile.t.ink } GradientStop { position: 1; color: tile.recording ? tile.t.hi : tile.t.glow } } }
            SequentialAnimation on opacity { running: tile.pending; loops: Animation.Infinite; alwaysRunToEnd: true; NumberAnimation { to: 0.35; duration: 450; easing.type: Easing.InOutQuad } NumberAnimation { to: 1; duration: 450; easing.type: Easing.InOutQuad } }
            Repeater { model: 7
                Item { required property int index; x: 15.5; y: 15.5; rotation: index * 360 / 7 + (7.4 - tile.iris) * 9
                    Vec { y: -tile.iris; d: "M-30 0H12L30 -8V-30H-30Z"; a: index % 2 ? tile.t.lo : tile.t.deep; b: index % 2 ? tile.t.mid : tile.t.lo; y0: -16; y1: 0 }
                    Vec { y: -tile.iris; d: "M-30 0H12"; line: Tones.alpha(tile.t.hi, 0.55); w: 0.7 } } }
        }
        Vec { d: "M17.5 21A13.5 13.5 0 0 1 27 12.8"; line: Qt.rgba(1, 1, 1, 0.55); w: 2 }
        Rectangle { x: 37; y: 33; width: 3; height: 3; radius: 1.5; color: "white"; opacity: 0.35 }
        // Under the pointer a recording shows what a click does: stop
        Rectangle { anchors.centerIn: undefined; x: 30 - width / 2; y: 26 - height / 2; width: 13 * tile.stop; height: width; radius: 3; color: tile.t.deep }
    }
    Layer { depth: 0.9
        Text { id: clock; x: 61; y: 0; height: 52; verticalAlignment: Text.AlignVCenter; opacity: tile.recording ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } }
            text: tile.time; color: tile.t.ink; font { family: Theme.font; pixelSize: 18; weight: Font.ExtraBold } } }
}

// A bell with the count on its body. The clapper lags behind the swing.
import QtQuick
import "Tones.js" as Tones
Tile {
    id: tile
    property int count: 0
    property bool fresh: false           // something new since it was last looked at
    property bool quiet: false           // do not disturb
    width: 60
    property real swing: 0
    property real clap: 0
    function ring() { sw.restart(); cl.restart(); }
    onHoveredChanged: if (hovered && !quiet) ring()
    component Swing: SequentialAnimation { id: q; property string prop; property real k: 1
        NumberAnimation { target: tile; property: q.prop; to: 15 * q.k; duration: 130; easing.type: Easing.OutSine }
        NumberAnimation { target: tile; property: q.prop; to: -12 * q.k; duration: 230; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: q.prop; to: 8 * q.k; duration: 220; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: q.prop; to: -4.5 * q.k; duration: 210; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: q.prop; to: 2 * q.k; duration: 200; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: q.prop; to: 0; duration: 200; easing.type: Easing.InOutSine } }
    Swing { id: sw; prop: "swing" }
    SequentialAnimation { id: cl; PauseAnimation { duration: 90 } Swing { prop: "clap"; k: 1.7 } }
    Layer {
        depth: -0.7
        Repeater { model: [["M8 17C5 23 5 30 8 36", 0], ["M2 13C-2 22 -2 31 2 40", 1], ["M52 17C55 23 55 30 52 36", 0], ["M58 13C62 22 62 31 58 40", 1]]
            Vec { required property var modelData; d: modelData[0]; line: tile.t.hi; w: 2; opacity: tile.quiet ? 0 : (tile.fresh ? 0.55 : 0.18) + tile.live * (0.45 - 0.2 * modelData[1]); Behavior on opacity { NumberAnimation { duration: 260 } } } }
    }
    Layer {
        depth: 0.5
        Item {
            width: 60; height: 52
            transform: Rotation { origin.x: 30; origin.y: 5; angle: tile.swing }
            Rectangle { x: 24.5; y: 38; width: 11; height: 11; radius: 5.5; transform: Rotation { origin.x: 5.5; origin.y: -30; angle: tile.clap - tile.swing }
                gradient: Gradient { GradientStop { position: 0; color: tile.t.mid } GradientStop { position: 1; color: tile.t.lo } } }
            Rectangle { x: 26; y: 2; width: 8; height: 9; radius: 4; color: tile.t.hi }
            Vec { d: "M30 6.5C20.5 6.5 14.5 13 14.5 21.5V29C14.5 33.5 10.5 35 10.5 39.5a2.3 2.3 0 0 0 2.3 2.3H47.2a2.3 2.3 0 0 0 2.3 -2.3C49.5 35 45.5 33.5 45.5 29V21.5C45.5 13 39.5 6.5 30 6.5Z"; a: tile.t.hi; b: tile.t.lo; y0: 6; y1: 42 }
            Vec { d: "M24 9.5C19.5 11.8 17 16 17 21.5V29"; line: Qt.rgba(1, 1, 1, 0.35); w: 1.6 }
            Rectangle { x: 11; y: 37; width: 38; height: 1.2; color: Tones.alpha(tile.t.deep, 0.35) }
        }
    }
    // Do not disturb: a bar across, with the ground showing around it
    Layer { depth: 0.8; opacity: tile.quiet ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Vec { d: "M11 45L49 7"; line: tile.t.top; w: 7 }
        Vec { d: "M11 45L49 7"; line: tile.t.glow; w: 3 } }
    Layer { depth: 1; Num { visible: tile.count > 0 && !tile.quiet; x: 30; y: 25.5; text: tile.count; color: tile.t.ink; size: 20 } }
}

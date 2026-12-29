// The security score on a faceted shield; a sheen sweeps over it.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property string score: "–"
    property string next: ""             // the score to expect after a restart
    property bool alarm: false           // a hole attackers are known to use
    width: next !== "" ? 116 : 66
    Behavior on width { Spring { kind: "snappy" } }
    readonly property string outline: "M33 3.5C39 7.5 46 9.3 53 9.6V25C53 37 45 45.5 33 50C21 45.5 13 37 13 25V9.6C20 9.3 27 7.5 33 3.5Z"
    property real sweep: 0
    onHoveredChanged: if (hovered) sheen.restart()
    NumberAnimation { id: sheen; target: tile; property: "sweep"; from: 0; to: 1; duration: 950; easing.type: Easing.InOutCubic }
    Layer {
        depth: -0.8
        Repeater { model: 3
            Vec { required property int index; d: tile.outline; line: tile.t.mid; w: 1.2; opacity: (0.5 - index * 0.14) * (0.45 + 0.55 * tile.live)
                transform: Scale { origin.x: 33; origin.y: 26; xScale: 1.22 + index * (0.2 + 0.08 * tile.live); yScale: xScale } } }
    }
    Layer {
        depth: 0.5
        Vec { d: tile.outline; a: tile.t.glow; b: tile.t.hi }
        Vec { d: "M33 6.4C38.3 9.8 44.4 11.6 50.5 12V25C50.5 35.6 43.6 43.2 33 47.3Z"; a: tile.t.mid; b: tile.t.lo }
        Vec { d: "M33 6.4C27.7 9.8 21.6 11.6 15.5 12V25C15.5 35.6 22.4 43.2 33 47.3Z"; a: tile.t.hi; b: tile.t.mid }
        Vec { visible: tile.sweep > 0 && tile.sweep < 1
            readonly property real s: 8 + 50 * tile.sweep
            // The band of light, cut to the shield by its own shape
            d: "M" + Math.max(15.5, Math.min(50.5, s)) + " 13L" + Math.max(15.5, Math.min(50.5, s + 9)) + " 12L" + Math.max(20, Math.min(46, s - 3)) + " 36L" + Math.max(20, Math.min(46, s - 11)) + " 36Z"
            a: Qt.rgba(1, 1, 1, 0.55); b: Qt.rgba(1, 1, 1, 0.1); y0: 12; y1: 36; opacity: Math.sin(Math.PI * tile.sweep) }
    }
    Layer { depth: 1.1; Num { x: 33; y: 26; text: tile.score; color: tile.t.ink; size: 20; shade: Tones.alpha(tile.t.deep, 0.7) } }
    // Cracked: attackers know a way in
    Layer { depth: 0.8; visible: tile.alarm
        Vec { d: "M39 7L35.5 13L40 16L36.5 20M29 47L31 41L27 38L30 34"; line: tile.t.deep; w: 1.8 } }
    Layer { depth: 0.9; visible: tile.next !== ""
        Vec { d: "M58 26L64 20L70 26M64 20.5V33"; line: tile.t.hi; w: 2.6; y: -1.5 * tile.live }
        Num { x: 90; y: 26; text: tile.next; color: tile.t.ink; size: 20 } }
}

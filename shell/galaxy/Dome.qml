// The security score: the dome over the colony. Its cells light up when it is
// looked at; with a known hole one of them is out.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property string score: "–"
    property string next: ""
    property bool alarm: false
    width: next !== "" ? 120 : 72
    Behavior on width { Spring { kind: "snappy" } }
    skyTop: "#0a1320"; skyBottom: "#16283a"
    property real sweep: 0
    onHoveredChanged: if (hovered) charge.restart()
    NumberAnimation { id: charge; target: tile; property: "sweep"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
    Layer { depth: -0.8; Stars { anchors.fill: parent; count: 12 } }
    Layer { depth: 0.2
        Glow { x: 36; y: 42; r: 42; color: tile.t.glow; core: 0.5 }
        Repeater { model: [[24, 9, 6], [30, 15, 6], [37, 12, 5], [43, 8, 5]]; Rectangle { required property var modelData; x: modelData[0]; y: 44 - modelData[1]; width: modelData[2]; height: modelData[1]; topLeftRadius: 1.5; topRightRadius: 1.5; gradient: Gradient { GradientStop { position: 0; color: M.hull.lit } GradientStop { position: 1; color: M.hull.lo } } } } }
    Layer { depth: 0.6
        Vec { d: "M8 44A28 35 0 0 1 64 44Z"; a: M.alpha(tile.t.glow, 0.42); b: M.alpha(tile.t.hi, 0.10); y0: 8; y1: 44 }
        Vec { d: "M36 9V44M22 14Q17 28 16 44M50 14Q55 28 56 44M12 28Q36 20 60 28M19 17.5Q36 12 53 17.5"; line: M.alpha(tile.t.glow, 0.45 + 0.4 * Math.sin(Math.PI * tile.sweep)); w: 1 }
        Vec { d: "M8 44A28 35 0 0 1 64 44"; line: tile.t.glow; w: 2 }
        Vec { visible: tile.alarm; d: "M50 14Q55 21 55.6 27Q49 24.4 45 24L43 15Z"; a: "#04070b" }
        Rectangle { x: 3; y: 43.4; width: 66; height: 5; radius: 1.5; gradient: Gradient { GradientStop { position: 0; color: M.hull.hi } GradientStop { position: 1; color: M.hull.lo } } } }
    Layer { depth: 1; Fig { x: 36; y: 28; text: tile.score; size: 20 } }
    Layer { depth: 0.9; visible: tile.next !== ""; Vec { d: "M74 20L82 26L74 32"; line: tile.t.hi; w: 2.4 } Fig { x: 99; y: 26; text: tile.next; size: 20 } }
}

// A booth of the circus: a tile with rays of paint behind its act. It performs
// for the pointer, and every few minutes unasked (`cue`).
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: booth
    property color paint: M.red
    property real bx: width / 2          // where the rays come from
    property real by: 30
    property real rays: 0.13             // how strong they are
    property bool cue: false
    property real time: 0                // seconds on stage
    skyTop: Qt.lighter(paint, 1.10)
    skyBottom: Qt.darker(paint, 1.55)
    live: hovered || cue ? 1 : 0
    FrameAnimation { running: booth.live > 0.01 && booth.visible; onTriggered: booth.time += Math.min(0.05, frameTime) }
    Timer { id: wait; interval: 30000 + 200000 * Math.random(); running: booth.visible && !booth.bare && Theme.effects; repeat: true
        onTriggered: { booth.cue = true; interval = 60000 + 200000 * Math.random(); end.restart(); } }
    Timer { id: end; interval: 2800; onTriggered: booth.cue = false }
    Layer { depth: -1; visible: booth.rays > 0
        Vec { x: booth.bx; y: booth.by; rotation: booth.time * 14 + 6; d: M.rays(11, Math.max(70, booth.width)); a: Qt.rgba(1, 1, 1, booth.rays) } }
}

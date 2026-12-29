// =============================================================================
// Glass look: the main figure of a scene. It is the thing that was clicked: it
// leaves its place in the bar, grows on the way and lands here; closing takes it
// back. Give it the size of what is in it, without any room around, and `from`
// if that is not the scene's origin. Up and sideways are springs of their own,
// so it flies in a curve.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: flight

    readonly property Item scene: { let p = parent; while (p && !p.isScene) p = p.parent; return p; }
    readonly property bool open: scene?.open ?? false
    property rect from: scene?.from ?? Qt.rect(0, 0, 0, 0)
    property real depth: 2

    property real across: 0
    property real down: 0
    property real grown: 0
    // Its own place on the canvas
    readonly property point home: { x; y; parent?.x; parent?.y; let px = 0, py = 0; for (let p = flight; p && p !== scene?.stage; p = p.parent) { px += p.x; py += p.y; } return Qt.point(px, py); }
    readonly property real small: from.height > 0 && height > 0 ? from.height / height : 0.1
    readonly property real size: small + (1 - small) * grown
    transform: [
        Scale { xScale: flight.size; yScale: flight.size },
        Translate {
            x: (flight.from.x - flight.home.x) * (1 - flight.across) - (flight.scene?.px ?? 0) * 9 * flight.depth * flight.across
            y: (flight.from.y - flight.home.y) * (1 - flight.down) - (flight.scene?.py ?? 0) * 6 * flight.depth * flight.across
        }
    ]
    onOpenChanged: move()
    Component.onCompleted: move()
    function move() {
        away.stop(); back.stop();
        if (open) away.start(); else back.start();
    }
    ParallelAnimation {
        id: away
        Spring { target: flight; property: "across"; to: 1; kind: "float" }
        Spring { target: flight; property: "down"; to: 1; kind: "glide" }
        Spring { target: flight; property: "grown"; to: 1; kind: "float" }
    }
    ParallelAnimation {
        id: back
        NumberAnimation { target: flight; property: "across"; to: 0; duration: 330; easing.type: Easing.InOutCubic }
        NumberAnimation { target: flight; property: "down"; to: 0; duration: 330; easing.type: Easing.InOutQuad }
        NumberAnimation { target: flight; property: "grown"; to: 0; duration: 330; easing.type: Easing.InOutCubic }
    }
}

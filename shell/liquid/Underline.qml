// =============================================================================
// Glass look: the choice among a few is marked by a short stroke of glass under
// it, not by a filled capsule. `host` is the (invisible) capsule that glides.
// The stroke follows with both ends on their own, the front one first: on the
// way it stretches like something liquid, at rest it is a straight cut bar.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: line

    required property Item host
    property color tone: Theme.accent
    property real reach: 13             // half its length

    visible: Theme.liquid
    parent: host.parent
    y: host.y + host.height - 6
    height: 4
    opacity: host.opacity

    readonly property real mid: host.x + host.width / 2
    property real slow: mid
    Behavior on slow { SmoothedAnimation { velocity: -1; duration: 240 } }
    x: Math.min(mid, slow) - reach
    width: 2 * reach + Math.abs(mid - slow)
    Rectangle {
        // Longer means thinner
        anchors.centerIn: parent
        width: parent.width
        height: 4 * Math.max(0.45, 2 * line.reach / Math.max(1, line.width))
        radius: 2
        color: line.tone
    }
}

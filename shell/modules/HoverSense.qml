// =============================================================================
// What the hover lights react to, in one place: where the pointer is over
// `watch`, and whether the light has been used up by a click. A press makes
// it flare, letting go puts it out, and it stays out until the pointer moves
// on or comes back - so nothing keeps glowing under a resting pointer, nor
// on a pill whose island has just covered it.
// =============================================================================
import QtQuick

Item {
    id: sense

    property Item watch: null
    property real margin: 0             // reach beyond the item's edges
    readonly property bool hovered: hover.hovered
    readonly property bool pressed: press.active
    // In `watch`. Hover pauses while a button is held, so a drag (sliders)
    // is followed through the press itself. Set by whichever of the two just
    // moved: after a drag the hover point still is where the drag began.
    property point position
    readonly property bool lit: pressed || (hovered && !spent)

    property bool spent: false
    property point spentAt
    readonly property real wake: 28     // travel that brings the light back

    onPressedChanged: if (!pressed) { spentAt = position; spent = true; }
    onHoveredChanged: spent = false
    onPositionChanged: {
        if (spent && !pressed && Math.hypot(position.x - spentAt.x, position.y - spentAt.y) > wake) spent = false;
    }

    // Lies on top so it hears of presses before the MouseAreas do; it only
    // listens and leaves the click to them
    parent: watch
    anchors.fill: parent
    anchors.margins: -margin
    z: 1000
    PointHandler {
        id: press
        acceptedButtons: Qt.AllButtons
        onPointChanged: if (active) sense.position = Qt.point(point.position.x - sense.margin, point.position.y - sense.margin)
    }
    HoverHandler {
        id: hover
        parent: sense.watch
        margin: sense.margin
        onPointChanged: if (!press.active) sense.position = point.position
    }
}

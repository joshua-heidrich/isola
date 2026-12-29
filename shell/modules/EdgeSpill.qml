// =============================================================================
// What a lit field sheds past a straight edge: its light runs out over a few
// pixels, so the cut in the middle of a bar pill is not a hard one. A child of
// the field, which it sits beside.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: spill

    property int side: 1               // -1 left, 1 right
    property color tint: Theme.accent
    property real strength: 0.2        // right at the edge
    property real room: 999            // to where the pill rounds off
    readonly property real reach: 16

    function shade(k) { return Qt.rgba(tint.r, tint.g, tint.b, strength * Math.pow(side > 0 ? k : 1 - k, 2)); }

    anchors { top: parent.top; bottom: parent.bottom }
    x: side < 0 ? -width : parent.width
    width: Math.max(0, Math.min(reach, room))
    visible: width > 0 && !Theme.clearType
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: spill.shade(1) }
        GradientStop { position: 0.25; color: spill.shade(0.75) }
        GradientStop { position: 0.5; color: spill.shade(0.5) }
        GradientStop { position: 0.75; color: spill.shade(0.25) }
        GradientStop { position: 1; color: spill.shade(0) }
    }
}

// =============================================================================
// Hairline divider between the segments of a GroupPill.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    readonly property bool divider: true
    width: 1
    height: 20
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.veil(Theme.textDim, 0.35)      // glass: room is enough
}

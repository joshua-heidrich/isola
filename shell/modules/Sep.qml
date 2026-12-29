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
    color: Qt.rgba(Theme.textDim.r, Theme.textDim.g, Theme.textDim.b, 0.35)
}

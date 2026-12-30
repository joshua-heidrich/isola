// =============================================================================
// Soft lower edge of a scrolling area: content dissolves into the sheet
// instead of being cut off mid-line; gone once the end is reached. Place it
// next to the flickable, not inside.
//   EdgeFade { flickable: body; anchors { left: body.left; right: body.right; bottom: body.bottom } }
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: fade

    required property Flickable flickable
    property color ground: Theme.skin.ground ?? Theme.base
    readonly property real left_: flickable.contentHeight - flickable.height - (flickable.contentY - flickable.originY)

    height: 56
    opacity: Math.min(1, Math.max(0, left_ / 40))
    visible: opacity > 0 && !Theme.clearType     // glass: no ground to fade into
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(fade.ground.r, fade.ground.g, fade.ground.b, 0) }
        GradientStop { position: 1; color: fade.ground }
    }
}

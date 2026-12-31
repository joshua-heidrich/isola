// =============================================================================
// Milk: the mark of the current row or cell. There is one of it, and it glides
// to the next one instead of going out here and coming up there. The highlight
// of a ListView or GridView with highlightFollowsCurrentItem: false.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: glide

    property Item at: null              // where it stands; its parent is that of this one
    property bool shown: true
    property real inset: 0
    property real rightInset: across
    property real across: inset
    property real radius: Theme.corner(14)
    property color color: Theme.veil(Theme.textDim, 0.14)
    property rect rail                  // a stroke in front of a row; no width: none
    // The first place is where it is, and not where it goes to; the same after it had gone out
    property bool settled: false
    onAtChanged: if (!at) settled = false; else if (!settled) Qt.callLater(() => settled = at !== null)

    visible: Theme.milk && at !== null && opacity > 0
    opacity: shown ? 1 : 0
    x: at ? at.x + across : 0
    y: at ? at.y + inset : 0
    width: at ? at.width - across - rightInset : 0
    height: at ? at.height - 2 * inset : 0
    Behavior on x { enabled: glide.settled && glide.opacity > 0.05; Spring { kind: "snappy" } }
    Behavior on y { enabled: glide.settled && glide.opacity > 0.05; Spring { kind: "snappy" } }
    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    Rectangle { anchors.fill: parent; radius: glide.radius; color: glide.color }
    Rectangle { x: glide.rail.x; y: glide.rail.y; width: glide.rail.width; height: glide.rail.height; radius: 2; color: Theme.accent; visible: width > 0 }
}

// =============================================================================
// Glass look: what opens is no island and no panel but a scene as large as the
// desk. What was clicked leaves the bar and grows into its main figure (Flight);
// everything else appears in the order the light reaches it, from there outwards
// (Rise). The desk behind steps out of focus (Focus.qml), the glass in front
// keeps it.
//
// A scene is drawn on a canvas 1728 high whatever the screen is, and `w` wide.
// It is the `scene` of an IslandPanel, which keeps the data and says when:
//   IslandPanel { id: cal; scene: Component { CalendarScene { panel: cal } } }
// =============================================================================
import QtQuick
import "../theme"

FocusScope {
    id: scene

    required property var panel         // the IslandPanel
    default property alias content: canvas.data
    readonly property bool isScene: true
    readonly property bool open: panel.expanded
    readonly property alias stage: canvas
    property Item hero: null            // the Flight, so the others can let it pass
    readonly property real k: Math.max(0.55, Math.min(width / 2700, height / 1728))
    readonly property real w: width / k
    readonly property real h: height / k

    // Where the light comes from: what was clicked, on the canvas
    readonly property rect from: Qt.rect(panel.originRect.x / k, panel.originRect.y / k, panel.originRect.width / k, panel.originRect.height / k)
    readonly property point origin: Qt.point(from.x + from.width / 2, from.y + from.height / 2)

    // The pointer moves the whole a little, near things more than far ones
    property real px: hover.hovered && open ? 2 * hover.point.position.x / Math.max(1, width) - 1 : 0
    property real py: hover.hovered && open ? 2 * hover.point.position.y / Math.max(1, height) - 1 : 0
    Behavior on px { SmoothedAnimation { velocity: -1; duration: 620 } }
    Behavior on py { SmoothedAnimation { velocity: -1; duration: 620 } }
    HoverHandler { id: hover }

    // How long it has been there: what comes later need not wait for the light
    property bool settled: false
    Timer { running: scene.open; interval: 1000; onTriggered: scene.settled = true }

    anchors.fill: parent
    focus: true
    Component.onCompleted: forceActiveFocus()

    MouseArea { anchors.fill: parent; anchors.topMargin: Theme.barHeight; onClicked: scene.panel.close() }
    Item {
        id: canvas
        width: scene.w
        height: scene.h
        scale: scene.k
        transformOrigin: Item.TopLeft
    }
    // (in a FocusScope unhandled keys of what has the focus end up here)
    // Escape takes one step back. A scene with something to leave first overrides
    // this: handling the key there is not enough, for both handlers would run
    function back() { panel.close(); }
    Keys.onPressed: ev => { if (ev.key === Qt.Key_Escape) { scene.back(); ev.accepted = true; } }
}

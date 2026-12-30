// =============================================================================
// Progress as the fill of a whole surface (a pill, a card): the surface itself
// fills from the left in the accent, within exactly its own outline - no bar
// inside the bar. What is still to come keeps a faint tint, the front is a
// clear edge that lights up towards it, and while work goes on a light runs
// through the filled part up to that edge. At rest (password, paused) the fill
// stands still, and in milk also when nobody has been at the sheet for a while
// (Theme.attended). At the end it runs to the edge and fades. First child of the
// surface; all of it is gradients, so nothing has to be clipped.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: fill

    property bool active: false        // there is something to show
    property bool moving: active       // false: rests
    property real progress: 0          // 0..1; -1: nobody knows, light only
    property color tone: Theme.accent
    Behavior on tone { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }

    // One that is over keeps its fill for the fade instead of rewinding
    readonly property real target: progress < 0 ? 1 : Math.min(1, progress)
    property real shown: 0
    onTargetChanged: if (active) shown = target
    onActiveChanged: shown = active ? target : shown > 0.85 ? 1 : shown
    Component.onCompleted: shown = active ? target : 0
    Behavior on shown { enabled: fill.visible && Theme.glide; NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

    // How much the edge stands out: not at all when there is none
    property real edge: progress < 0 ? 0 : 1
    Behavior on edge { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    readonly property real px: 1 / Math.max(1, width)
    // A fresh run already reaches past the rounded corner
    readonly property real least: Math.min(0.5, 0.6 * Math.min(radius, height / 2) * px)
    readonly property real front: Math.min(1 - 2 * px, least + (1 - least) * Math.max(0, shown))
    readonly property real lip: Math.max(px, front - 70 * px)
    function shade(a) { return Theme.veil(tone, a); }

    anchors.fill: parent
    radius: parent?.radius ?? 0
    opacity: active ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: fill.active ? 300 : 700; easing.type: Easing.InOutCubic } }

    // Milk: up to where the work is the surface is a window. Whatever is written there turns to ink by
    // itself (milk.frag)
    color: "transparent"
    Item {
        visible: Theme.milk
        width: fill.width * fill.front; height: fill.height
        clip: true
        Rectangle {
            width: fill.width; height: fill.height; radius: fill.radius
            color: Qt.colorEqual(fill.tone, Theme.accent) ? Theme.fill : Theme.says(fill.tone)
        }
    }
    gradient: Theme.milk ? null : shading
    Gradient {
        id: shading
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: fill.shade(0.32) }
        GradientStop { position: Math.min(fill.lip, fill.front - fill.px / 2); color: fill.shade(0.36) }
        GradientStop { position: fill.front; color: fill.shade(0.36 + 0.26 * fill.edge) }
        GradientStop { position: fill.front + 1.5 * fill.px; color: fill.shade(0.36 - 0.28 * fill.edge) }
        GradientStop { position: 1; color: fill.shade(0.36 - 0.28 * fill.edge) }
    }

    // Glass: a thread along the lower edge, full up to where the work is
    Loader {
        active: Theme.liquid && fill.visible
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 5 }
        sourceComponent: Rectangle {
            implicitHeight: 5
            color: "transparent"
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; radius: 1; color: Theme.trace(Theme.text, 0.2) }
            Rectangle { height: 5; radius: 2.5; width: Math.max(5, parent.width * Math.max(0, fill.shown)); color: fill.tone }
        }
    }

    // The light, cut off at the front
    Rectangle {
        id: light
        property real t: 0
        readonly property real half: 80 * fill.px
        readonly property real mid: -half + (fill.front + 2 * half) * t
        function pos(x) { return Math.min(fill.front, Math.max(0, x)); }
        function lit(x) { return fill.shade(0.26 * Math.max(0, 1 - Math.abs(pos(x) - mid) / half)); }

        anchors.fill: parent
        radius: fill.radius
        opacity: fill.moving && Theme.glide ? 1 : 0
        visible: opacity > 0 && !Theme.milk
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: light.pos(light.mid - light.half); color: light.lit(light.mid - light.half) }
            GradientStop { position: light.pos(light.mid); color: light.lit(light.mid) }
            GradientStop { position: light.pos(light.mid + light.half); color: light.lit(light.mid + light.half) }
            GradientStop { position: fill.front + fill.px; color: fill.shade(0) }
        }
        SequentialAnimation on t {
            running: fill.visible && fill.moving && Theme.glide
            loops: Animation.Infinite
            NumberAnimation { from: 0; to: 1; duration: 1900; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 500 }
        }
    }
}

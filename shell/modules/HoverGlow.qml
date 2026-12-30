// =============================================================================
// Hover cue shared by pills and tiles: a soft light in the accent that
// follows the pointer through the whole surface. Declare it once as the
// first child of the surface itself: it takes the surface's outline, runs to its very edge, and has
// no outline of its own inside. It watches the pointer by itself. Tall cards
// take HoverCard, list rows and grid cells HoverField. In the bar's pills it
// covers only what a click would hit (GroupPill, bar/Hotspot.qml).
// Milk: no light, the glass there is a chip.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: glow

    // Whose hover counts: the item the MouseArea on top belongs to, when the
    // light sits in a background of its own below it
    property Item watch: parent
    property real margin: 0
    property bool active: true          // false: no light now
    property bool aimed: true           // false: the pointer is on none of the parts it is for
    property real rest: 0               // light in the whole surface, away from the pointer
    property real offset: 0             // where it lies in `watch`, when it moves about in there
    property real reach: 130            // from the pointer to where it ends
    property bool onAccent: false       // the surface is filled: light it in white
    property bool onPicture: false      // milk: the surface has colors of its own, no code
    property color tint: onAccent ? "#ffffff" : Theme.accent
    property real strength: onAccent ? 0.48 : 0.38
    readonly property bool lit: active && aimed && sense.lit

    // It appears right under the pointer and trails it a little from then on.
    // In the coordinates of `watch`, so it stays there while the surface moves
    property real at: 0
    readonly property real pointer: glow.mapFromItem(watch, sense.position).x + offset
    readonly property real spot: at - offset
    onPointerChanged: if (lit) at = pointer
    onLitChanged: if (lit) at = pointer
    Behavior on at { enabled: glow.opacity > 0.05; NumberAnimation { duration: sense.pressed ? 70 : 260; easing.type: Easing.OutCubic } }

    HoverSense { id: sense; watch: glow.watch; margin: glow.margin }

    anchors.fill: parent
    radius: parent?.radius ?? 0
    // (milk: one more chip on whatever is there, a dyed one as well: milk.frag reads every step of it)
    opacity: !lit ? 0 : sense.pressed || Theme.milk && !onPicture ? 1 : 0.8
    visible: opacity > 0 && !Theme.liquid      // glass: the pointer lights the glass itself
    Behavior on opacity { NumberAnimation { duration: glow.lit || !glow.active ? Theme.animFast
        : sense.hovered && !glow.aimed ? Theme.animBase : 2 * Theme.animSheet; easing.type: Easing.OutCubic } }

    // A bell curve around the pointer; what lies outside the surface is cut
    // off at its edge, so the stops move with the light
    function pos(k) { return Math.max(0, Math.min(1, (spot + k * reach) / Math.max(1, width))); }
    function level(x) {
        return rest + (strength - rest) * (0.5 + 0.5 * Math.cos(Math.PI * Math.min(1, Math.abs(x - spot) / reach)));
    }
    function shade(k) {
        const a = level(pos(k) * width);
        return Qt.rgba(tint.r, tint.g, tint.b, a);
    }
    color: !Theme.milk ? "transparent" : onPicture ? Qt.rgba(1, 1, 1, 0.12) : Theme.hoverOn(parent)
    gradient: Theme.milk ? null : light
    Gradient {
        id: light
        orientation: Gradient.Horizontal
        GradientStop { position: glow.pos(-1); color: glow.shade(-1) }
        GradientStop { position: glow.pos(-0.8); color: glow.shade(-0.8) }
        GradientStop { position: glow.pos(-0.6); color: glow.shade(-0.6) }
        GradientStop { position: glow.pos(-0.4); color: glow.shade(-0.4) }
        GradientStop { position: glow.pos(-0.2); color: glow.shade(-0.2) }
        GradientStop { position: glow.pos(0); color: glow.shade(0) }
        GradientStop { position: glow.pos(0.2); color: glow.shade(0.2) }
        GradientStop { position: glow.pos(0.4); color: glow.shade(0.4) }
        GradientStop { position: glow.pos(0.6); color: glow.shade(0.6) }
        GradientStop { position: glow.pos(0.8); color: glow.shade(0.8) }
        GradientStop { position: glow.pos(1); color: glow.shade(1) }
    }
}

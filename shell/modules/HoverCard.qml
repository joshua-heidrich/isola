// =============================================================================
// HoverGlow for surfaces that are tall as well as wide (cards, big tiles): a
// round pool of light under the pointer, cut off by the card's own outline.
// First child of the card.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"

Shape {
    id: glow

    // Whose hover counts: the item the MouseArea on top belongs to, when the
    // light sits in a background of its own below it
    property Item watch: parent
    property real margin: 0
    property bool active: true          // false: no light now
    property bool onAccent: false       // the surface is filled: light it in white
    property real reach: 210
    property real strength: onAccent ? 0.48 : 0.33
    property real radius: parent?.radius ?? 0
    property bool lit: active && sense.lit

    property real cx: 0
    property real cy: 0
    property point pointer: glow.mapFromItem(watch, sense.position)
    function track() { if (lit) { cx = pointer.x; cy = pointer.y; } }
    onPointerChanged: track()
    onLitChanged: track()
    Component.onCompleted: track()
    Behavior on cx { enabled: glow.opacity > 0.05; NumberAnimation { duration: pressed ? 70 : 260; easing.type: Easing.OutCubic } }
    Behavior on cy { enabled: glow.opacity > 0.05; NumberAnimation { duration: pressed ? 70 : 260; easing.type: Easing.OutCubic } }

    property bool pressed: sense.pressed
    HoverSense { id: sense; watch: glow.watch; margin: glow.margin }

    function shade(a) {
        const c = onAccent ? Qt.rgba(1, 1, 1, 1) : Theme.accent;
        return Qt.rgba(c.r, c.g, c.b, a * strength);
    }

    anchors.fill: parent
    // (milk: a full chip, on another one the material knows the two of them by how dense they are)
    opacity: !lit ? 0 : pressed || Theme.milk && !onAccent ? 1 : 0.8
    visible: opacity > 0 && !Theme.liquid      // glass: the pointer lights the glass itself
    Behavior on opacity { NumberAnimation { duration: glow.lit ? Theme.animFast : 2 * Theme.animSheet; easing.type: Easing.OutCubic } }
    preferredRendererType: Shape.CurveRenderer

    RadialGradient {
        id: light
        centerX: glow.cx; centerY: glow.cy; centerRadius: glow.reach
        focalX: glow.cx; focalY: glow.cy
        GradientStop { position: 0; color: glow.shade(1) }
        GradientStop { position: 0.25; color: glow.shade(0.85) }
        GradientStop { position: 0.5; color: glow.shade(0.5) }
        GradientStop { position: 0.75; color: glow.shade(0.15) }
        GradientStop { position: 1; color: glow.shade(0) }
    }
    ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillColor: glow.onAccent ? Qt.rgba(1, 1, 1, 0.12) : Theme.chip
        fillGradient: Theme.milk ? null : light
        PathRectangle { width: glow.width; height: glow.height; radius: Math.min(glow.radius, glow.width / 2, glow.height / 2) }
    }
}

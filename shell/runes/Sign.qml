// A place in the bar of runes: no surface of its own, only what is drawn. It
// is as high as the bar, so the edge of the screen belongs to it. Under the
// pointer a light runs along the strokes once, they glow up, and the shine
// behind the bar (BarLight, drawn by Veil.qml) glides over to it.
import QtQuick
import "../theme"
import "../services"
import "../tiles/Tones.js" as Tones
Item {
    id: sign
    property color hue: Theme.accent
    property real sat: 0.8
    property real alarm: 0               // 0..1: from an ink to a warning colour
    property bool clickable: true
    property real rest: 0.85             // strength of the strokes at rest
    default property alias scene: stage.data
    signal clicked()
    Behavior on hue { ColorAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on alarm { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on sat { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    readonly property var t: Tones.make(hue, Theme.lightBase, sat)
    readonly property color calm: Theme.lightBase ? t.glow : Qt.tint(t.glow, "#33ffffff")
    readonly property color strong: Theme.lightBase ? Tones.rgb(0.54, 0.19, t.h) : Tones.rgb(0.75, 0.17, t.h)
    readonly property color stroke: Qt.rgba(calm.r + (strong.r - calm.r) * alarm, calm.g + (strong.g - calm.g) * alarm, calm.b + (strong.b - calm.b) * alarm, 1)
    readonly property color ink: t.ink
    readonly property color light: Theme.lightBase ? Qt.tint(t.glow, Tones.alpha(t.ink, 0.6)) : Qt.tint(t.glow, "#b0ffffff")
    readonly property real strength: rest + (1 - rest) * live
    property real run: 0

    readonly property bool hovered: hover.hovered
    property real live: hovered ? 1 : 0
    Behavior on live { NumberAnimation { duration: sign.hovered ? 380 : 700; easing.type: Easing.OutCubic } }
    property real px: hovered ? Math.max(-1, Math.min(1, 2 * hover.point.position.x / width - 1)) : 0
    property real py: hovered ? Math.max(-1, Math.min(1, 2 * hover.point.position.y / height - 1)) : 0
    Behavior on px { SmoothedAnimation { velocity: -1; duration: 300 } }
    Behavior on py { SmoothedAnimation { velocity: -1; duration: 300 } }
    // In a wide sign the shine follows the pointer
    function shine() { BarLight.at(sign, width / 2 + (width > 110 ? px * (width / 2 - 40) : 0), Math.min(width, 110), t.hi); }
    function kindle() { spark.restart(); }
    NumberAnimation { id: spark; target: sign; property: "run"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutSine }
    onHoveredChanged: {
        if (hovered) { kindle(); shine(); } else BarLight.leave(sign);
    }
    onWidthChanged: if (hovered) shine()
    onPxChanged: if (hovered && width > 110) shine()
    onEnabledChanged: if (!enabled) BarLight.leave(sign)
    Component.onDestruction: BarLight.leave(sign)

    width: 60
    height: Theme.barHeight
    HoverHandler { id: hover; cursorShape: sign.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { id: press; enabled: sign.clickable; onTapped: { BarLight.flash(); sign.clicked(); } }
    // The origin of the scene is the middle of the sign
    Item {
        id: stage
        readonly property real px: sign.px
        readonly property real py: sign.py
        x: sign.width / 2; y: sign.height / 2
        scale: press.pressed ? 0.93 : 1 + 0.03 * sign.live
        transformOrigin: Item.TopLeft
        Behavior on scale { enabled: press.pressed || sign.live === 1; Spring { kind: "press" } }
    }
}

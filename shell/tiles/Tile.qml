// =============================================================================
// The tile: a small window onto one object, close enough that the object runs
// past the frame. Material, light and depth are the same for all of them:
//   light    from above. The body is a shade darker at the foot, a hairline of
//            light lies on the upper rim, a soft shadow below
//   depth    the scene is made of layers (Layer.qml). Under the pointer the
//            tile leans towards it and the layers shift by their depth
//   shine    a reflection follows the pointer across the surface
//   motion   nothing moves at rest. `live` (0..1) wakes the scene on hover
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets
import "../theme"
import "Tones.js" as Tones

Item {
    id: tile

    property color hue: dress.hue ?? Theme.accent
    property real sat: 1
    property color skyTop: t.top
    property color skyBottom: t.bottom
    // Another look can dress the tiles (skin.tile): `radius`, `margin` of the
    // face, `back` and `front` as Components below and above it (get `tile`),
    // `dark` for tiles that stay dark in the light, `hue` instead of the accent
    property bool plain: false
    readonly property var dress: plain ? ({}) : Theme.skin.tile ?? ({})
    readonly property bool light: Theme.lightBase && !dress.dark
    property var t: Tones.make(hue, light, sat)
    property real radius: dress.radius ?? 16
    property bool clickable: true
    property bool bare: false                // only the scene, without glass and frame (TilePanel.qml)
    Behavior on hue { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on sat { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    default property alias scene: stage.data
    property alias over: front.data          // on top, not clipped to the scene's shine
    signal clicked()

    readonly property bool hovered: hover.hovered
    readonly property bool pressed: press.pressed
    // Pointer inside the tile, -1..1, eased; back to 0 when it leaves
    property real px: hovered ? Math.max(-1, Math.min(1, 2 * hover.point.position.x / width - 1)) : 0
    property real py: hovered ? Math.max(-1, Math.min(1, 2 * hover.point.position.y / height - 1)) : 0
    Behavior on px { SmoothedAnimation { velocity: -1; duration: 260 } }
    Behavior on py { SmoothedAnimation { velocity: -1; duration: 260 } }
    property real live: hovered ? 1 : 0
    Behavior on live { NumberAnimation { duration: tile.hovered ? 420 : 620; easing.type: Easing.OutCubic } }

    height: 52
    width: 60

    HoverHandler { id: hover; cursorShape: tile.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { id: press; enabled: tile.clickable; onTapped: tile.clicked() }

    RectangularShadow {
        visible: !tile.bare
        anchors.fill: body
        y: 0
        offset: Qt.vector2d(0, 2 + 3 * tile.live)
        radius: tile.radius
        blur: 12 + 12 * tile.live
        spread: -1
        // Faint on purpose: Hyprland lays the glass of the bar's surface under
        // everything denser than a tenth
        color: Qt.rgba(0, 0, 0, 0.14)
        scale: body.scale
    }

    Item {
        id: body
        anchors.fill: parent
        scale: tile.pressed ? 0.95 : 1 + Math.min(0.045, 5 / tile.width) * tile.live
        Behavior on scale { enabled: tile.pressed || tile.live === 1; Spring { kind: "press" } }
        transform: [
            Rotation { origin.x: tile.width / 2; origin.y: tile.height / 2; axis { x: 0; y: 1; z: 0 } angle: tile.px * Math.min(9, 460 / tile.width) },
            Rotation { origin.x: tile.width / 2; origin.y: tile.height / 2; axis { x: 1; y: 0; z: 0 } angle: -tile.py * 9 }]

        // The rim: a hairline that catches the light above and fades below
        Rectangle {
            visible: !tile.bare && !tile.dress.back
            anchors.fill: parent
            radius: tile.radius
            antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint(tile.skyTop, Qt.rgba(1, 1, 1, tile.light ? 0.9 : 0.30)) }
                GradientStop { position: 0.45; color: Qt.tint(tile.skyTop, Qt.rgba(1, 1, 1, tile.light ? 0.5 : 0.08)) }
                GradientStop { position: 1; color: Qt.tint(tile.skyBottom, Qt.rgba(1, 1, 1, 0.05)) }
            }
        }
        Loader { anchors.fill: parent; active: !tile.bare && !!tile.dress.back; sourceComponent: tile.dress.back ?? null; onLoaded: item.tile = tile }
        ClippingRectangle {
            id: face
            visible: !tile.bare
            anchors.fill: parent
            anchors.margins: tile.dress.margin ?? 1
            radius: Math.max(0, tile.radius - anchors.margins)
            color: tile.skyBottom
            Rectangle {
                anchors.fill: parent
                gradient: Gradient { GradientStop { position: 0; color: tile.skyTop } GradientStop { position: 1; color: tile.skyBottom } }
            }
            // In the tile's own coordinates, whatever the rim takes
            Item { id: glass; x: -face.anchors.margins; y: x; width: tile.width; height: tile.height
                Item { id: stage; parent: tile.bare ? body : glass; width: tile.width; height: tile.height } }
            // The reflection
            Glow { x: (0.5 + 0.5 * tile.px) * tile.width; y: (0.5 + 0.5 * tile.py) * tile.height - 8; r: 58; color: tile.light ? "white" : tile.t.glow; core: tile.light ? 0.5 : 0.20; opacity: tile.live }
        }
        Loader { anchors.fill: parent; active: !tile.bare && !!tile.dress.front; sourceComponent: tile.dress.front ?? null; onLoaded: item.tile = tile }
        Item { id: front; anchors.fill: parent }
    }
}

// =============================================================================
// Hover cue for what has no surface at rest because it is one of many (rows
// of a list, icons in a grid, days of a month): a quiet field with a clear
// outline fades in and carries the same light as the buttons. `active` may
// also come from the keyboard; the light then rests in the middle.
// Real buttons do not use this: they show their surface all the time.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: field

    property bool active: sense.hovered
    // The field marks the current row: after a click only the light goes out
    property bool selection: false
    readonly property bool shown: active && (selection || !sense.spent || sense.pressed)
    property real radius: Theme.corner(14)
    property real reach: 170

    anchors.fill: parent
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: field.shown ? Theme.animBase : 2 * Theme.animSheet; easing.type: Easing.OutCubic } }
    HoverSense { id: sense; watch: field.parent }

    // Glass: no field. A short stroke comes out of nothing, in front of a row
    // and under anything else, and the pointer brings its own light
    readonly property bool row: width > 3 * height
    Rectangle {
        visible: Theme.liquid
        readonly property real reach: field.shown ? 1 : 0
        property real grown: reach
        Behavior on grown { Spring { kind: "pop" } }
        width: field.row ? 4 : 26 * grown
        height: field.row ? 0.52 * field.height * grown : 4
        radius: 2
        color: Theme.accent
        x: field.row ? 0 : (field.width - width) / 2
        y: field.row ? (field.height - height) / 2 : field.height - height
    }

    // Long lists have one of these per row: built only while it shows
    Loader {
        anchors.fill: parent
        active: field.shown || field.opacity > 0
        sourceComponent: Rectangle {
            visible: !Theme.liquid
            radius: field.radius
            color: Theme.veil(Theme.textDim, 0.14)
            HoverCard {
                visible: opacity > 0 && !Theme.milk
                lit: !sense.spent || sense.pressed
                pressed: sense.pressed
                reach: field.reach
                pointer: sense.hovered
                    ? Qt.point(sense.position.x - field.x, sense.position.y - field.y)
                    : Qt.point(field.width / 2, field.height / 2)
            }
        }
    }
}

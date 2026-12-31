// Milk: a tile that is switched on opens from its sign outward: a drop of clear glass around the sign that
// grows until it is the tile, and the wallpaper in it stands still in its place. Off it closes over the sign.
// First child of the tile, below what is written there: the material inks that where the glass has come.
import QtQuick
import "../../theme"
import ".."

Rectangle {
    id: opening

    property bool on: false
    property real from: tile.height / 2     // where the sign has its middle, from the top of the tile
    property real across: tile.width / 2    // and from its left
    readonly property Item tile: parent

    // Only what happens while somebody looks moves
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => settled = true)
    property real way: on ? 1 : 0
    Behavior on way { enabled: opening.settled && opening.tile.visible; Spring { kind: "opening" } }

    // It begins as a disc around the sign, which only fades (smaller than that, inside the sign, it could not be
    // read), and is round as long as it is small: the height is there before the width is
    readonly property real wide: Math.max(0, Math.min(1, (way - 0.14) / 0.86))
    readonly property real tall: 1 - Math.pow(1 - wide, 1.7)
    readonly property real seed: Math.min(50, tile.height)
    width: seed + (tile.width - seed) * wide
    height: seed + (tile.height - seed) * tall
    opacity: Math.max(0, Math.min(1, way / 0.14))
    x: Math.max(0, across - seed / 2) * (1 - wide)
    y: Math.max(0, from - seed / 2) * (1 - tall)
    // (a row of a pane ends straight where another one begins)
    property bool above: false
    property bool below: false
    function corner(flat) { return Math.min(width, height) / 2 + ((flat ? 0 : Math.min(tile.radius, tile.height / 2)) - Math.min(width, height) / 2) * Math.pow(wide, 3); }
    radius: corner(false)
    topLeftRadius: corner(above); topRightRadius: corner(above)
    bottomLeftRadius: corner(below); bottomRightRadius: corner(below)
    visible: Theme.milk && way > 0
}

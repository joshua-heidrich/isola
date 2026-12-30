// Milk: the clear glass of a list of tiles in which one is chosen. It is one piece that runs from tile to tile;
// each shows the part of it that is on it, and between them it passes behind the milk. `way`: a Passage.
import QtQuick
import "../../theme"

Rectangle {
    id: passing

    property Passage way: null
    property real origin: 0             // where the tile begins, in the coordinates of the passage
    property bool on: false
    readonly property real top_: Math.max(0, (way?.rear ?? 0) - origin)
    readonly property real end_: Math.min(parent.height, (way?.front ?? 0) - origin)

    y: top_
    width: parent.width
    height: Math.max(0, end_ - top_)
    radius: Math.min(parent.radius, height / 2)
    visible: Theme.milk && height > 1
    color: Theme.fill
}

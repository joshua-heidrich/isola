// The material already reserves the 8 by 8 arrival mark. Leave its centre
// alone for older renderers. Three corners tell profile.frag which area to
// measure, in logical screen coordinates. No IPC on an animated selection.
import QtQuick

Item {
    id: region
    required property rect box
    property real strength: 1
    visible: box.width > 0 && box.height > 0 && strength > 0
    // A coordinate has a coarse byte (16 logical pixels) and a fraction.
    // The width can cover a whole column, the height a pair of rows.
    Rectangle {
        x: 0; y: 5; width: 3; height: 3
        color: Qt.rgba(0, 1, region.strength, 1)
    }
    Rectangle {
        x: 5; y: 0; width: 3; height: 3
        color: Qt.rgba(Math.floor(region.box.x / 16) / 255, Math.floor(region.box.y / 16) / 255,
                       region.box.width / 765, 1)
    }
    Rectangle {
        x: 5; y: 5; width: 3; height: 3
        color: Qt.rgba(region.box.x % 16 / 16, region.box.y % 16 / 16, region.box.height / 255, 1)
    }
}

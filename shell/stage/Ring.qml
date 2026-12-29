// A ring around its origin, seen at an angle: `flat` 1 is a circle.
import QtQuick
Item {
    id: g
    property real r: 100
    property real flat: 1
    property real w: 4
    property color color: "white"
    width: 0; height: 0
    visible: r > 0 && w > 0
    Rectangle { x: -g.r; y: -g.r; width: 2 * g.r; height: width; radius: g.r; antialiasing: true; color: "transparent"; border { width: g.w; color: g.color; pixelAligned: false } transform: Scale { origin.y: g.r; yScale: g.flat } }
}

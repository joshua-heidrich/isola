// Over the scene: the shadow of the frame.
import QtQuick
import "Mat.js" as M
Item {
    property Item tile
    readonly property real r: (tile?.radius ?? 12) - 4.4
    Rectangle { anchors.fill: parent; anchors.margins: 4.4; radius: parent.r; color: "transparent"; antialiasing: true; border { width: 1; color: "#60200008" } }
    Rectangle { x: 9; y: 4.6; width: parent.width - 18; height: 2.4; gradient: Gradient { GradientStop { position: 0; color: "#50200008" } GradientStop { position: 1; color: "transparent" } } }
}

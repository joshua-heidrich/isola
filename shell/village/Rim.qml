// The frame of a tile: a gilded bar with a groove, lit from above.
import QtQuick
import "Mat.js" as M
Item {
    id: rim
    property Item tile
    property real r: tile?.radius ?? 6
    Rectangle { anchors.fill: parent; radius: rim.r; color: "#150b04"; antialiasing: true }
    Rectangle { anchors.fill: parent; anchors.margins: 0.8; radius: rim.r - 0.8; antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.12; color: M.gold.lit } GradientStop { position: 0.45; color: M.gold.mid }
            GradientStop { position: 0.8; color: M.gold.lo } GradientStop { position: 0.94; color: M.gold.mid } GradientStop { position: 1; color: M.gold.lit } } }
    Rectangle { anchors.fill: parent; anchors.margins: 0.8; radius: rim.r - 0.8; antialiasing: true; color: M.gold.hi; opacity: 0.45 * (rim.tile?.live ?? 0) }
    Rectangle { anchors.fill: parent; anchors.margins: 2.6; radius: rim.r - 2.4; color: "#190d05"; antialiasing: true }
}

// The frame of a booth: brass, with lamps that chase each other once it wakes.
import QtQuick
import "Mat.js" as M
Item {
    id: f
    property Item tile
    readonly property real r: tile?.radius ?? 12
    Rectangle { anchors.fill: parent; radius: f.r; antialiasing: true; color: M.brass.deep }
    Rectangle { anchors.fill: parent; anchors.margins: 0.6; radius: f.r - 0.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.lit } GradientStop { position: 0.5; color: M.brass.mid } GradientStop { position: 1; color: M.brass.lo } } }
    Bulbs { anchors.fill: parent; r: f.r; run: Math.floor((f.tile?.time ?? 0) * 9) / 2 % 1 }
}

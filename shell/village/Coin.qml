// Half out of the sleeve of a song: a gold coin instead of a record.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    property Item tile
    property real angle
    width: 42; height: 42
    Rectangle { anchors.fill: parent; radius: 21; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.5; color: M.gold.mid } GradientStop { position: 1; color: M.gold.lo } } }
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 18; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.lo } GradientStop { position: 1; color: M.gold.lit } } }
    Rectangle { anchors.fill: parent; anchors.margins: 4.2; radius: 17; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.lit } GradientStop { position: 1; color: M.gold.mid } } }
    Item { x: 21; y: 21; rotation: parent.angle
        Repeater { model: 24; Item { required property int index; rotation: index * 15; Rectangle { x: -0.7; y: -15.6; width: 1.4; height: 1.4; radius: 0.7; color: M.gold.lo } } }
        Vec { d: "M0 -12L2.6 -3.6L11.4 -3.7L4.2 1.4L7 9.7L0 4.6L-7 9.7L-4.2 1.4L-11.4 -3.7L-2.6 -3.6Z"; a: M.gold.hi; b: M.gold.lo; y0: -12; y1: 10 } }
}

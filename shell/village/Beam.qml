// What the tiles of a group are mounted on: a plank between two gilded points.
import QtQuick
import QtQuick.Effects
import "../tiles"
import "Mat.js" as M
Item {
    id: beam
    RectangularShadow { x: -8; y: 13; width: parent.width + 16; height: 30; radius: 4; blur: 10; color: "#40000000" }
    Repeater { model: 2
        Vec { required property int index; x: index ? beam.width + 4 : -4; y: 26; transform: Scale { xScale: index ? 1 : -1 }
            d: "M0 -11L7 -5Q8 -1.6 13 0Q8 1.6 7 5L0 11Z"; a: M.gold.hi; b: M.gold.lo; y0: -11; y1: 11 } }
    Rectangle { x: -5; y: 11; width: parent.width + 10; height: 30; radius: 2; clip: true
        gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.07; color: M.gold.mid } GradientStop { position: 0.071; color: M.wood.lit } GradientStop { position: 0.5; color: M.wood.mid } GradientStop { position: 0.929; color: M.wood.lo } GradientStop { position: 0.93; color: M.gold.lit } GradientStop { position: 1; color: M.gold.lo } } }
}

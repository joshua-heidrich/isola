// What the tiles of a group are mounted on: a rail of the ship.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: rail
    Vec { d: "M-13 26L-5 13H" + (rail.width + 5) + "L" + (rail.width + 13) + " 26L" + (rail.width + 5) + " 39H-5Z"; a: "#e63a4d60"; b: "#e6101820"; y0: 13; y1: 39 }
    Vec { d: "M-13 26L-5 13H" + (rail.width + 5) + "L" + (rail.width + 13) + " 26L" + (rail.width + 5) + " 39H-5Z"; line: M.hull.lit; w: 1 }
    Repeater { model: 2; Rectangle { required property int index; x: index ? rail.width + 4.6 : -6.6; y: 25; width: 2; height: 2; radius: 1; color: M.beam.lit } }
}

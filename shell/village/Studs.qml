// Over the scene: the shade the frame throws into it, and a stud on each corner.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: s
    property Item tile
    Rectangle { x: 3.6; y: 3.6; width: parent.width - 7.2; height: 9; radius: 2; gradient: Gradient { GradientStop { position: 0; color: "#80000000" } GradientStop { position: 1; color: "transparent" } } }
    Repeater { model: 4
        Vec { required property int index; x: index % 2 ? s.width - 3.4 : 3.4; y: index > 1 ? s.height - 3.4 : 3.4
            d: "M0 -3.6L3.6 0L0 3.6L-3.6 0Z"; a: M.gold.hi; b: M.gold.lo; y0: -3.6; y1: 3.6 } }
}

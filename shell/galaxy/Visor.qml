// Over the scene: the corners of the plate, and a light that comes on under the pointer.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: v
    property Item tile
    Repeater { model: 4; Vec { required property int index; x: index % 2 ? v.width : 0; y: index > 1 ? v.height : 0
        transform: Scale { xScale: index % 2 ? -1 : 1; yScale: index > 1 ? -1 : 1 }
        d: "M2 2H8.2L2 8.2Z"; a: M.hull.lo } }
    Repeater { model: 4; Vec { required property int index; x: index % 2 ? v.width : 0; y: index > 1 ? v.height : 0
        transform: Scale { xScale: index % 2 ? -1 : 1; yScale: index > 1 ? -1 : 1 }
        d: "M2.2 7.8L7.8 2.2"; line: index > 1 ? M.hull.mid : M.hull.hi; w: 1 } }
    Rectangle { x: (parent.width - width) / 2; y: parent.height - 3.4; width: (parent.width - 18) * (0.22 + 0.78 * (v.tile?.live ?? 0)); height: 1.6; radius: 0.8; color: M.beam.lit; opacity: 0.55 + 0.45 * (v.tile?.live ?? 0) }
}

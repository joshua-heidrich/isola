// The settings: the water wheel that drives everything. It turns while the
// system works, and when it is looked at.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property bool busy: false
    width: 66
    skyTop: "#6f8f9c"; skyBottom: "#2a3b3c"
    Spin { id: wheel; speed: tile.busy ? 50 : tile.hovered ? 80 : 0; inertia: 1.2 }
    Layer { depth: -0.4; Vec { d: "M42 6H70V50H42Z"; a: M.stone.lit; b: M.stone.lo; y0: 6; y1: 50 } Vec { d: "M44 14H54M56 14H66M48 21H60M44 28H52M56 28H66M48 35H60"; line: "#38000000"; w: 1 } Vec { d: "M38 8L70 -8V6L42 12Z"; a: "#a85534"; b: "#6e2f1c"; y0: -6; y1: 12 } }
    Layer { depth: 0.6
        Item { x: 31; y: 27; rotation: wheel.angle
            Rectangle { x: -21; y: -21; width: 42; height: 42; radius: 21; color: "transparent"; antialiasing: true; border { width: 4.4; color: M.wood.mid } }
            Rectangle { x: -21; y: -21; width: 42; height: 42; radius: 21; color: "transparent"; antialiasing: true; border { width: 1.3; color: M.wood.hi } }
            Repeater { model: 8; Item { required property int index; rotation: index * 45
                Rectangle { x: -1.5; y: -18; width: 3; height: 18; color: M.wood.lit; antialiasing: true }
                Vec { d: "M-5.4 -24.5H5.4L4 -17H-4Z"; a: M.wood.hi; b: M.wood.lo; y0: -24; y1: -17 } } }
            Rectangle { x: -6; y: -6; width: 12; height: 12; radius: 6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.lo } } }
            Rectangle { x: -2; y: -2; width: 4; height: 4; radius: 2; color: M.gold.deep } } }
    Layer { depth: 0.9
        Vec { d: "M-4 43Q8 39.5 20 43T44 43T72 42V56H-4Z"; a: "#d07fc0d2"; b: "#e02f6076"; y0: 41; y1: 50 }
        Vec { x: 3 * Math.sin(wheel.angle / 16); d: "M4 45.5Q10 43.5 16 45.5M26 46.5Q33 44.5 40 46.5M48 45.5Q53 44 58 45.5"; line: "#b0ffffff"; w: 1.1 } }
}

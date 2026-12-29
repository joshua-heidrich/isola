// The software: a crate of planks. Its lid swings up, the cloth on it has the
// colour of the state.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: crate
    property Item tile
    readonly property real open: tile?.open ?? 0
    readonly property var t: tile?.t ?? ({ hi: "white", mid: "gray", lo: "black", glow: "white" })
    Glow { x: 34; y: 20; r: 26; color: "#ffd772"; core: 0.7 * Math.min(1, crate.open) }
    Vec { d: "M10 19H58V52H10Z"; a: M.wood.lit; b: M.wood.lo; y0: 19; y1: 50 }
    Vec { d: "M10 27.5H58M10 36H58M10 44.5H58"; line: "#58000000"; w: 1 }
    Vec { d: "M14 23.5H30M38 31.5H54M15 40H26M44 48H54"; line: "#26ffe0b0"; w: 0.9 }
    // The cloth over the front
    Vec { d: "M22 19H46V45L34 50.5L22 45Z"; a: crate.t.mid; b: crate.t.lo; y0: 19; y1: 50 }
    Vec { d: "M24.4 19V43.4L34 47.8L43.6 43.4V19"; line: M.alpha(M.gold.hi, 0.6); w: 1 }
    Vec { d: "M10 19H15.5V52H10ZM52.5 19H58V52H52.5Z"; a: M.wood.hi; b: M.wood.mid; y0: 19; y1: 50 }
    Repeater { model: 4; Rectangle { required property int index; x: index % 2 ? 54.2 : 11.7; y: index > 1 ? 43 : 23.5; width: 2.2; height: 2.2; radius: 1.1; color: M.gold.hi } }
    Item { y: -3.5 * crate.open
        transform: Rotation { origin.x: 9; origin.y: 19; angle: -24 * crate.open }
        Vec { d: "M7 11.5H61V19.5H7Z"; a: M.wood.hi; b: M.wood.mid; y0: 11; y1: 20 }
        Vec { d: "M7 11.5H61V13H7Z"; a: "#50ffe9c0" }
        Vec { d: "M13 11.5H18V19.5H13ZM50 11.5H55V19.5H50Z"; a: M.gold.hi; b: M.gold.lo; y0: 11; y1: 20 }
        Vec { d: "M22 11.5H46V19.5H22Z"; a: crate.t.hi; b: crate.t.mid; y0: 11; y1: 20 } }
}

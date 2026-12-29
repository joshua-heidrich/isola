// The software: a cargo container. Its hatch slides open, the lamps and the
// painted field have the colour of the state.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: cargo
    property Item tile
    readonly property real open: Math.min(1, tile?.open ?? 0)
    readonly property var t: tile?.t ?? ({ hi: "white", mid: "gray", lo: "black", glow: "white" })
    Glow { x: 34; y: 18; r: 26; color: cargo.t.glow; core: 0.65 * cargo.open }
    Vec { d: "M9 21L13 17H55L59 21V48L56 51H12L9 48Z"; a: M.hull.lit; b: M.hull.lo; y0: 17; y1: 51 }
    Vec { d: "M13 25V46M16.4 25V46M51.6 25V46M55 25V46"; line: "#60000000"; w: 1.4 }
    Vec { d: "M20 22H48V44L45 47H23L20 44Z"; a: cargo.t.mid; b: cargo.t.lo; y0: 22; y1: 47 }
    Vec { d: "M20 22H48V44L45 47H23L20 44Z"; line: M.alpha(cargo.t.hi, 0.7); w: 1 }
    Vec { d: "M14 17H54L51 20H17Z"; a: "#04070b" }
    // Hatch: two halves that part
    Vec { x: -13 * cargo.open; d: "M12 11H34V18.5H9V14Z"; a: M.hull.hi; b: M.hull.mid; y0: 11; y1: 19 }
    Vec { x: 13 * cargo.open; d: "M34 11H56L59 14V18.5H34Z"; a: M.hull.hi; b: M.hull.mid; y0: 11; y1: 19 }
    Vec { x: -13 * cargo.open; d: "M18 14.8H29"; line: cargo.t.glow; w: 2 }
    Vec { x: 13 * cargo.open; d: "M39 14.8H50"; line: cargo.t.glow; w: 2 }
}

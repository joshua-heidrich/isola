// A rider at full gallop with a pennant, about 110 high, looking to the right.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: r
    property real step: 0
    property int kind: 0
    property int dir: 1
    property real size: 1
    property color cloth: ["#a8342a", "#2f5f9e", "#c08a2c", "#4d7a3a"][kind % 4]
    readonly property color coat: ["#7a4a26", "#3a2a20", "#c9b79a", "#94602f"][(kind * 3) % 4]
    readonly property color mane: ["#2a180c", "#120c08", "#7d6a50", "#3c220e"][(kind * 3) % 4]
    readonly property real beat: Math.sin(step)
    width: 0; height: 0
    transform: Scale { xScale: r.dir * r.size; yScale: r.size }
    Rectangle { x: -44; y: -5; width: 92 - 14 * r.beat; height: 9; radius: 4.5; color: "#38000000"; antialiasing: true }
    Item {
        y: -7 - 7 * Math.max(0, r.beat); rotation: -5 * Math.cos(r.step)
        component Leg: Item { id: leg; property real a; property real b; property color c: r.coat
            rotation: a
            Vec { d: "M-6 -4C-6 6 -4 12 -3 20H3C4.4 12 6.4 5 6 -4Z"; a: leg.c; b: Qt.darker(leg.c, 1.25); y0: -4; y1: 20 }
            Item { y: 18; rotation: leg.b
                Vec { d: "M-3 -1L-2.4 15H2.6L3 -1Z"; a: Qt.darker(leg.c, 1.2); b: Qt.darker(leg.c, 1.5); y0: 0; y1: 15 }
                Vec { d: "M-3 14H3.2L5 20H-3.4Z"; a: "#1c120a" } } }
        // Tail
        Vec { x: -34; y: -52; d: "M2 -3C-10 -12 -22 -6 -34 4C-26 2 -20 4 -18 10C-12 2 -4 4 3 6Z"; a: r.mane; rotation: 10 * r.beat }
        Leg { x: -24; y: -40; a: 38 * Math.sin(r.step + 0.5); b: 34 + 30 * Math.cos(r.step + 0.5); c: Qt.darker(r.coat, 1.4) }
        Leg { x: 21; y: -40; a: -44 * Math.sin(r.step + 0.7); b: 26 - 28 * Math.cos(r.step + 0.7); c: Qt.darker(r.coat, 1.4) }
        // Barrel, neck and head in one line
        Vec { d: "M-37 -50C-36 -62 -22 -64 -8 -62C4 -60 14 -62 22 -68C29 -76 34 -88 42 -92L43 -98L48 -92C56 -90 62 -82 68 -75C70 -71 67 -67 62 -68C56 -69 52 -72 49 -72C45 -62 40 -52 33 -43C24 -33 4 -31 -10 -33C-24 -31 -37 -36 -37 -50Z"; a: Qt.lighter(r.coat, 1.25); b: Qt.darker(r.coat, 1.35); y0: -94; y1: -32 }
        Vec { d: "M43 -95C34 -94 26 -84 20 -72C17 -68 12 -66 9 -64C20 -64 28 -68 33 -76C36 -82 41 -86 45 -89Z"; a: r.mane }
        Rectangle { x: 50.6; y: -86.6; width: 3; height: 3.4; radius: 1.5; color: "#120a04" }
        Vec { d: "M63 -76L51 -74L47 -90M51 -74C40 -66 24 -64 10 -66"; line: "#3a1d0c"; w: 1.7 }
        Leg { x: -27; y: -42; a: 40 * Math.sin(r.step); b: 34 + 30 * Math.cos(r.step) }
        Leg { x: 25; y: -42; a: -46 * Math.sin(r.step + 0.2); b: 26 - 28 * Math.cos(r.step + 0.2) }
        // Cloth over the horse
        Vec { d: "M-20 -63C-8 -61 2 -61 12 -63L14 -40Q-2 -34 -22 -40Z"; a: Qt.lighter(r.cloth, 1.15); b: Qt.darker(r.cloth, 1.5); y0: -63; y1: -36 }
        Vec { d: "M-21.6 -43Q-2 -37 13.8 -43"; line: M.gold.lit; w: 2.2 }
        // The rider
        Item { x: -4; y: -62; rotation: 8 + 5 * r.beat
            Vec { d: "M-4 -2C2 0 8 4 13 12L10 26H4L6 14L-6 6Z"; a: "#5a4028"; b: "#2e1d10"; y0: 0; y1: 26 }
            Vec { d: "M-8 -30Q0 -34 8 -30C10 -20 10 -8 9 2Q0 6 -9 2C-10 -8 -10 -20 -8 -30Z"; a: "#d9dde2"; b: "#6d747c"; y0: -32; y1: 4 }
            Vec { d: "M-6 -29Q0 -32 6 -29L7 2H-7Z"; a: Qt.lighter(r.cloth, 1.2); b: Qt.darker(r.cloth, 1.4); y0: -30; y1: 2 }
            Vec { d: "M0 -26L1.6 -20.4L7 -20L2.6 -16.6L4.4 -11L0 -14.4L-4.4 -11L-2.6 -16.6L-7 -20L-1.6 -20.4Z"; a: M.gold.lit; scale: 0.8; y: -3 }
            Vec { d: "M-9 -46C-9 -54 -5 -58 0.6 -58C6.6 -58 9.6 -54 9.6 -46L10 -36Q5 -31 -1 -31.4Q-9 -33 -9 -40Z"; a: "#eef1f4"; b: "#7b828a"; y0: -58; y1: -32 }
            Rectangle { x: 1; y: -47; width: 9; height: 2.6; color: "#1a1d22" }
            Vec { d: "M-1 -57C-6 -68 -18 -66 -24 -58C-16 -60 -10 -58 -6 -52Z"; a: r.cloth; b: Qt.darker(r.cloth, 1.3); y0: -66; y1: -52; rotation: -4 * r.beat }
            // Lance and pennant
            Item { x: 8; y: -16; rotation: 16
                Rectangle { x: -1.6; y: -74; width: 3.2; height: 104; radius: 1.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#c08a4a" } GradientStop { position: 1; color: "#6a4320" } } }
                Vec { d: "M-4 -73L0 -90L4 -73Z"; a: "#f4f6f8"; b: "#8c949c"; y0: -90; y1: -73 }
                Vec { readonly property real s: 5 * Math.sin(r.step * 1.7); d: "M0 -70C-14 " + (-74 + s) + " -26 " + (-64 - s) + " -44 " + (-66 + s) + "L-34 " + (-57 + s) + "L-46 " + (-48 + s) + "C-28 " + (-46 - s) + " -14 " + (-54 + s) + " 0 -48Z"; a: Qt.lighter(r.cloth, 1.25); b: Qt.darker(r.cloth, 1.35); y0: -74; y1: -46 } }
            Vec { d: "M-6 -27C-2 -24 4 -18 10 -15L8 -10C0 -13 -6 -18 -9 -23Z"; a: "#eef1f4"; b: "#858c94"; y0: -27; y1: -10 } }
        // A round shield at the side
        Item { x: -14; y: -66; rotation: 4 * r.beat
            Rectangle { x: -12; y: -12; width: 24; height: 24; radius: 12; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.lo } } }
            Rectangle { x: -9.6; y: -9.6; width: 19.2; height: 19.2; radius: 9.6; antialiasing: true; color: Qt.darker(r.cloth, 1.2) }
            Rectangle { x: -3; y: -3; width: 6; height: 6; radius: 3; color: M.gold.lit; antialiasing: true } }
    }
}

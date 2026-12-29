// A window is built: stone by stone from the ground, on a scaffold, by people
// who are glad when it is done. Until its stones are laid there is wallpaper.
import QtQuick
import "../stage"
import "../tiles"
import "Mat.js" as M
Act {
    id: act
    property rect at
    ms: 2300
    readonly property int rows: Math.max(4, Math.min(9, Math.round(at.height / 120)))
    readonly property int cols: Math.max(4, Math.min(11, Math.round(at.width / 150)))
    readonly property real sw: at.width / cols
    readonly property real sh: at.height / rows
    readonly property real a: 0.10
    readonly property real b: 0.76
    readonly property real laid: span(a, b) * rows * cols         // stones so far
    readonly property int row: Math.min(rows - 1, Math.floor(laid / cols))
    readonly property real col: Math.min(cols, laid - row * cols)
    readonly property bool leftwards: row % 2 === 1
    readonly property bool done: t >= b
    readonly property real beat: t * ms / 1000
    readonly property real folk: Math.max(1.2, Math.min(2.2, at.height / 500))

    // What is still missing: all rows above, and the rest of this one
    Wall { visible: !act.done; scene: act.scene; x: act.at.x; y: act.at.y; width: act.at.width; height: act.at.height - (act.row + 1) * act.sh }
    Wall { visible: !act.done; scene: act.scene; readonly property real gone: Math.floor(act.col) * act.sw; x: act.at.x + (act.leftwards ? 0 : gone); width: act.at.width - gone; y: act.at.y + act.at.height - (act.row + 1) * act.sh; height: act.sh }
    // The plan on the ground: cord and pegs
    Rectangle { x: act.at.x; y: act.at.y; width: act.at.width; height: act.at.height; color: "transparent"; border { width: 2; color: "#d9b46a" } opacity: 0.7 * act.during(0, 0.8, 0.08) }

    // ---- The stones: dropped in, set, and gone again once the wall holds ----
    Repeater { model: act.rows * act.cols
        Item { id: s; required property int index
            readonly property int r: Math.floor(index / act.cols)
            readonly property int c: r % 2 ? act.cols - 1 - index % act.cols : index % act.cols
            readonly property real from: act.a + (act.b - act.a) * index / (act.rows * act.cols)
            readonly property real inn: act.span(from - 0.035, from)
            readonly property real off: act.span(from + 0.05, from + 0.15)
            visible: inn > 0 && off < 1
            x: act.at.x + c * act.sw; y: act.at.y + act.at.height - (r + 1) * act.sh - 46 * (1 - act.inn(inn) )
            opacity: Math.min(1, 2 * inn) * (1 - off)
            // Two rows of blocks, laid in bond
            Repeater { model: 5
                Rectangle { required property int index; readonly property bool low: index > 1
                    x: (low ? [0, 0.27, 0.77][index - 2] : index * 0.5) * act.sw + 1.5; width: (low ? [0.27, 0.5, 0.23][index - 2] : 0.5) * act.sw - 3; y: (low ? 0.5 : 0) * act.sh + 1.5; height: act.sh / 2 - 3; radius: 5; antialiasing: true
                    readonly property real k: act.rnd(s.index * 5 + index)
                    gradient: Gradient { GradientStop { position: 0; color: M.mix(M.stone.hi, M.stone.lit, k) } GradientStop { position: 0.12; color: M.mix(M.stone.lit, M.stone.mid, 0.7 * k) } GradientStop { position: 1; color: M.mix(M.stone.mid, M.stone.lo, k) } }
                    border { width: 1.5; color: M.stone.deep } } } } }

    // ---- The scaffold: grows with the wall, and falls ----
    Item { id: frame
        readonly property real fall: act.span(0.80, 0.97)
        readonly property real high: Math.min(act.rows, act.laid / act.cols + 1.15) * act.sh
        opacity: act.span(0.02, 0.08) * (1 - act.span(0.92, 0.97))
        Repeater { model: 3
            Rectangle { required property int index; readonly property real h: Math.min(act.at.height + 40, frame.high + 50) * act.out(act.span(0.02, 0.12))
                x: act.at.x - 16 + index * (act.at.width + 32) / 2 - 5; width: 10; height: h; y: act.at.y + act.at.height - h; radius: 3; antialiasing: true
                transformOrigin: Item.Bottom; rotation: [-1, 0.6, 1][index] * 82 * act.inn(frame.fall)
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.wood.hi } GradientStop { position: 1; color: M.wood.lo } } } }
        // Planks: one stays every second course, one climbs along
        Repeater { model: Math.ceil(act.rows / 2) + 1
            Item { id: plank; required property int index; readonly property bool lift: index === 0
                readonly property real level: lift ? act.laid / act.cols : 2 * index - 1
                visible: lift ? !act.done || frame.fall > 0 : act.laid / act.cols > level
                x: act.at.x - 30; y: act.at.y + act.at.height - Math.min(act.rows - 0.4, level) * act.sh + (lift ? 0 : 0) + act.inn(frame.fall) * (act.at.height * 0.9)
                rotation: (index % 2 ? 1 : -1) * 16 * frame.fall
                Rectangle { width: act.at.width + 60; height: 11; radius: 2; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.wood.hi } GradientStop { position: 1; color: M.wood.lo } } border { width: 1; color: M.wood.deep } }
                Repeater { model: 3; Vec { required property int index; x: 14 + index * (act.at.width + 32) / 2; y: -5; d: "M-7 0L7 20M7 0L-7 20M-8 6H8M-8 12H8"; line: "#e6cf96"; w: 2.4 } } } }
    }
    // Two on the lift, right where the next stone goes
    Repeater { model: 2
        Folk { required property int index
            readonly property real edge: act.leftwards ? act.at.width - act.col * act.sw : act.col * act.sw
            visible: act.t > 0.08 && act.t < 0.86
            x: Math.max(act.at.x + 20, Math.min(act.at.x + act.at.width - 20, act.at.x + edge + (index ? 74 : -58) * act.folk)); y: act.at.y + act.at.height - Math.min(act.rows - 0.4, act.laid / act.cols) * act.sh + act.at.height * 1.1 * act.inn(act.span(0.80, 0.86))
            size: act.folk; kind: index + 1; dir: index ? -1 : 1; tool: "hammer"
            arm: 20 + 105 * Math.pow(Math.abs(Math.sin(act.beat * 11 + index * 1.7)), 0.6); joy: act.span(0.76, 0.79) } }

    // ---- The ground crew ----
    Repeater { model: Math.max(3, Math.min(6, Math.round(act.at.width / 330)))
        Folk { id: man; required property int index
            readonly property bool hauls: index % 3 !== 1
            readonly property real home: act.at.x + act.at.width * (index + 0.5) / Math.max(3, Math.min(6, Math.round(act.at.width / 330)))
            readonly property real side: index % 2 ? 1 : -1
            readonly property real come: act.out(act.span(0.0, 0.13 + 0.03 * index))
            readonly property real leave: act.inn(act.span(0.90, 1))
            readonly property real way: hauls && act.t < 0.76 ? Math.sin(act.beat * 2.6 + index) : 0
            x: home + way * 70 + side * (1 - come) * 260 + side * leave * 320; y: act.at.y + act.at.height - 6
            size: act.folk * 1.1; kind: index
            dir: act.t > 0.9 ? side : come < 1 ? -side : hauls && act.t < 0.76 ? (Math.cos(act.beat * 2.6 + index) > 0 ? 1 : -1) : side
            walk: joy > 0 ? 0 : hauls || come < 1 || act.t > 0.9 ? 1 : 0; step: act.beat * 16 + index
            tool: act.t > 0.76 ? "" : hauls ? (index % 2 ? "stone" : "sack") : "pick"
            arm: hauls || act.t > 0.76 ? 0 : 20 + 110 * Math.abs(Math.sin(act.beat * 9))
            joy: act.t > 0.77 && act.t < 0.92 ? Math.abs(Math.sin((act.t - 0.77) * 63 + index)) : 0
            opacity: Math.min(1, 3 * come) * (1 - act.span(0.95, 1)) } }
    Repeater { model: 5
        Puff { required property int index; x: act.at.x + act.at.width * (index + 0.5) / 5; y: act.at.y + act.at.height; r: 120; p: act.span(0.02 * index, 0.24 + 0.02 * index); color: "#e2d3ae" } }
    Repeater { model: 6
        Puff { required property int index; x: act.at.x + act.at.width * index / 5; y: act.at.y + act.at.height; r: 150; p: act.span(0.86 + 0.01 * (index % 3), 1); color: "#e2d3ae" } }
    // The flag on the roof
    Item { x: act.at.x + act.at.width / 2; y: act.at.y + 4; scale: act.back(act.span(0.76, 0.84)) * act.folk; opacity: 1 - act.span(0.94, 1); visible: act.t > 0.76
        Rectangle { x: -2.4; y: -70; width: 4.8; height: 72; radius: 2; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.lo } } }
        Vec { readonly property real s: 5 * Math.sin(act.beat * 12); d: "M2 -68C16 " + (-74 + s) + " 28 " + (-60 - s) + " 58 " + (-66 + s) + "V" + (-36 + s) + "C30 " + (-30 - s) + " 18 " + (-44 + s) + " 2 -36Z"; a: "#d04a34"; b: "#7e1f16"; y0: -70; y1: -34 } }
}

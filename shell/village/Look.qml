// Village: wood, gold and parchment. The bar is a small economy, and what happens
// on the desk is done by villagers (Stage.qml).
import QtQuick
import "../theme"
import "../services"
import "../tiles"
import "Mat.js" as M
QtObject {
    readonly property string label: "Village"
    readonly property real spacing: 34
    readonly property real inset: 0
    readonly property real collapsed: 8
    readonly property FontLoader a: FontLoader { source: "fonts/IsolaKeep-Regular.ttf" }
    readonly property FontLoader b: FontLoader { source: "fonts/IsolaKeep-Bold.ttf" }
    readonly property FontLoader c: FontLoader { source: "fonts/IsolaKeepText-Regular.ttf" }
    readonly property FontLoader d: FontLoader { source: "fonts/IsolaKeepText-Bold.ttf" }
    readonly property bool light: Theme.lightBase
    readonly property var skin: ({
        font: "Isola Keep Text", headFont: "Isola Keep",
        accent: light ? "#9a3a1f" : "#ecc463", accentFg: light ? "#fff4d6" : "#2c1804",
        danger: light ? "#b3261e" : "#ff8a66", dangerFg: light ? "#ffffff" : "#3a0d02",
        text: light ? "#2e1c0c" : "#f7ead0", textDim: light ? "#6d4f2c" : "#cdb78d",
        surface: light ? "#ecd9ab" : "#2f1d10", surfaceAlt: light ? "#e2cb94" : "#3d2716",
        islandRadius: 12, corner: 5, pill: 5,
        ground: light ? "#ecd7a6" : "#1c100a",
        card: light ? Qt.rgba(1, 0.97, 0.86, 0.62) : Qt.rgba(0.56, 0.36, 0.18, 0.34),
        cardTrack: light ? Qt.rgba(0.45, 0.28, 0.10, 0.26) : Qt.rgba(0, 0, 0, 0.45),
        shade: (c, plate) => {
            if (plate.strong > 0.5 && light) return [Qt.lighter(c, 1.22), Qt.darker(c, 1.22)];
            if (plate.strong > 0.5) return [Qt.lighter(c, 1.14), Qt.darker(c, 1.42)];
            return plate.kind === "sunk" ? [Qt.darker(c, 1.3), c] : [Qt.rgba(c.r, c.g, c.b, Math.min(1, c.a * 1.2)), Qt.rgba(c.r * 0.72, c.g * 0.72, c.b * 0.72, c.a)];
        },
        trim: trim, beam: beam,
        tile: { dark: true, hue: "#ecc463", font: "Isola Keep Text", radius: 6, margin: 3.6, back: rim, front: studs, disc: coin, box: crate }
    })
    readonly property Component trim: Component { Trim {} }
    readonly property Component beam: Component { Beam {} }
    readonly property Component rim: Component { Rim {} }
    readonly property Component studs: Component { Studs {} }
    readonly property Component coin: Component { Coin {} }
    readonly property Component crate: Component { Crate {} }
    readonly property Component panel: Component { Keep {} }

    readonly property Component stage: Component { Stage {} }

    readonly property Component spaces: Component { Banners {} }
    readonly property Component tools: Component { Tools { shell: Looks.bar } }
    readonly property Component load: Component { Loads { shell: Looks.bar } }
    readonly property Component health: Component { Stores { shell: Looks.bar } }
    readonly property Component system: Component { Realm { shell: Looks.bar } }
    readonly property Component center: Component { Center { shell: Looks.bar } }
    readonly property Component preview: Component {
        Item { property bool on
            Vec { x: -30; y: -26; d: M.tower(6, 22, 16, 48, 3); a: M.stone.hi; b: M.stone.lo; y0: 14; y1: 48 }
            Vec { x: -30; y: -26; d: M.tower(38, 54, 16, 48, 3); a: M.stone.hi; b: M.stone.lo; y0: 14; y1: 48 }
            Vec { x: -30; y: -26; d: M.tower(20, 40, 25, 48, 4); a: M.stone.lit; b: M.stone.deep; y0: 24; y1: 48 }
            Vec { x: -30; y: -26; d: "M25 48V39A5 5 0 0 1 35 39V48Z"; a: M.wood.deep }
            Vec { x: -30; y: -26; d: "M30 24V4L46 8.5L31.4 13V24Z"; a: Theme.palette.accent; b: M.wood.lo; y0: 4; y1: 24 }
            Vec { x: -30; y: -26; d: "M-14 48.6H74"; line: M.gold.lit; w: 2 } }
    }
}

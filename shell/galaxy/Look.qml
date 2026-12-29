// Galaxy: hull plates, worlds and resources. What happens on the desk is done by
// drones, ships and stranger things (Stage.qml).
import QtQuick
import "../theme"
import "../services"
import "../tiles"
import "Mat.js" as M
QtObject {
    readonly property string label: "Galaxy"
    readonly property bool night: true       // space is dark, whatever the theme
    readonly property real spacing: 36
    readonly property real inset: 0
    readonly property real collapsed: 6
    readonly property FontLoader a: FontLoader { source: "fonts/DejaVuSansCondensed.ttf" }
    readonly property FontLoader b: FontLoader { source: "fonts/DejaVuSansCondensed-Bold.ttf" }
    readonly property var skin: ({
        font: "DejaVu Sans Condensed",
        accent: "#6fbcf5", accentFg: "#04131f", danger: "#ff6a5e", dangerFg: "#2a0502",
        text: "#e6f0f9", textDim: "#93abc1", surface: "#121d29", surfaceAlt: "#1b2938",
        islandRadius: 8, corner: 4, pill: 4, ground: "#070b11",
        card: Qt.rgba(0.24, 0.36, 0.48, 0.34), cardTrack: Qt.rgba(0.01, 0.02, 0.04, 0.62),
        shade: (c, plate) => plate.strong > 0.5 ? [Qt.lighter(c, 1.22), Qt.darker(c, 1.55)]
            : plate.kind === "sunk" ? [Qt.darker(c, 1.3), c] : [Qt.rgba(c.r * 1.1, c.g * 1.1, c.b * 1.1, Math.min(1, c.a * 1.25)), Qt.rgba(c.r * 0.55, c.g * 0.6, c.b * 0.7, c.a)],
        trim: trim, beam: beam,
        tile: { font: "DejaVu Sans Condensed", radius: 5, margin: 2.4, back: hull, front: visor, disc: moon, box: cargo }
    })
    readonly property Component trim: Component { Trim {} }
    readonly property Component beam: Component { Rail {} }
    readonly property Component hull: Component { Hull {} }
    readonly property Component visor: Component { Visor {} }
    readonly property Component moon: Component { Moon {} }
    readonly property Component cargo: Component { Cargo {} }
    readonly property Component panel: Component { Bridge {} }

    readonly property Component stage: Component { Stage {} }

    readonly property Component spaces: Component { Worlds {} }
    readonly property Component tools: Component { Tools { shell: Looks.bar } }
    readonly property Component load: Component { Resources { shell: Looks.bar } }
    readonly property Component health: Component { Dock { shell: Looks.bar } }
    readonly property Component system: Component { Systems { shell: Looks.bar } }
    readonly property Component center: Component { Center { shell: Looks.bar } }
    readonly property Component preview: Component {
        Item { property bool on
            Ball { x: -34; y: 2; r: 11; kind: 0 }
            Ball { x: 0; y: 0; r: 18; kind: 3 }
            Ball { x: 34; y: -3; r: 9; kind: 6 } }
    }
}

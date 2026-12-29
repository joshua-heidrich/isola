// Circus: every function is an act. Nothing here is sensible (Stage.qml).
import QtQuick
import "../theme"
import "../services"
import "../tiles"
import "Mat.js" as M
QtObject {
    readonly property string label: "Circus"
    readonly property bool night: true       // under the big top it is always evening
    readonly property real spacing: 38
    readonly property real inset: 0
    readonly property real collapsed: 12
    readonly property FontLoader a: FontLoader { source: "fonts/IsolaCircus-Regular.ttf" }
    readonly property FontLoader b: FontLoader { source: "fonts/IsolaCircus-Bold.ttf" }
    readonly property FontLoader c: FontLoader { source: "fonts/Rye-Regular.ttf" }
    readonly property FontLoader d: FontLoader { source: "fonts/LilitaOne-Regular.ttf" }
    readonly property var skin: ({
        font: "Isola Circus", headFont: "Rye", eyebrowFont: "Isola Circus",
        accent: "#ffc93c", accentFg: "#4a0d1c", danger: "#ff5468", dangerFg: "#2a0208",
        text: "#fff4de", textDim: "#dcb8c0", surface: "#3a1034", surfaceAlt: "#521a44",
        islandRadius: 24, corner: 12, ground: "#1d0a2c",
        card: Qt.rgba(1, 0.72, 0.62, 0.13), cardTrack: Qt.rgba(0.05, 0, 0.06, 0.45),
        shade: (c, plate) => plate.strong > 0.5 ? [Qt.lighter(c, 1.15), Qt.darker(c, 1.28)]
            : plate.kind === "sunk" ? [Qt.darker(c, 1.2), c] : [Qt.rgba(c.r, c.g, c.b, Math.min(1, c.a * 1.35)), Qt.rgba(c.r * 0.9, c.g * 0.7, c.b * 0.9, c.a * 0.8)],
        trim: trim, beam: beam,
        tile: { font: "Isola Circus", radius: 13, margin: 4.4, dark: true, hue: "#ff6f9e", back: frame, front: glare, disc: ball, box: box }
    })
    readonly property Component trim: Component { Trim {} }
    readonly property Component beam: Component { Pole {} }
    readonly property Component frame: Component { Frame {} }
    readonly property Component glare: Component { Glare {} }
    readonly property Component ball: Component { Mirrorball {} }
    readonly property Component box: Component { Surprise {} }
    readonly property Component panel: Component { Curtain {} }

    readonly property Component stage: Component { Stage {} }

    readonly property Component spaces: Component { Hats {} }
    readonly property Component tools: Component { Tools { shell: Looks.bar } }
    readonly property Component load: Component { Loads { shell: Looks.bar } }
    readonly property Component health: Component { Health { shell: Looks.bar } }
    readonly property Component system: Component { Systems { shell: Looks.bar } }
    readonly property Component center: Component { Center { shell: Looks.bar } }
    readonly property Component preview: Component { Item { property bool on
        Clownhead { scale: 0.82; joy: parent.on ? 1 : 0.2; Behavior on joy { NumberAnimation { duration: 300 } } }
        Vec { x: -30; y: -6; rotation: 14; d: M.star(6.4, 0.45); a: M.gold } Vec { x: 30; y: 4; rotation: -10; d: M.star(5, 0.45); a: "#ff8ac0" } } }
}

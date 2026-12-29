// Tiles: a drawing for every value. An island is its tile opened wide: the same
// material, lit from above, with the scene large in the corner; the surfaces
// in it are smaller tiles, buttons stand out, tracks are carved in.
import QtQuick
import "../theme"
import "../services"
import "Tones.js" as Tones
QtObject {
    readonly property string label: "Tiles"
    readonly property real spacing: 18
    readonly property real inset: 0
    readonly property real collapsed: 16

    readonly property bool light: Theme.lightBase
    readonly property var t: Tones.make(Theme.accent, light, 1)
    readonly property var skin: ({
        islandRadius: 26, corner: 15, pill: 15,
        ground: Tones.rgb(light ? 0.915 : 0.180, 0.036 * Math.min(1, Tones.lch(Theme.accent).C / 0.07), Tones.lch(Theme.accent).h),
        card: Qt.rgba(t.lo.r, t.lo.g, t.lo.b, light ? 0.62 : 0.34),
        cardTrack: Qt.rgba(t.deep.r, t.deep.g, t.deep.b, light ? 0.5 : 0.75),
        shade: (c, plate) => {
            if (plate.kind === "sunk") return [Qt.tint(c, Qt.rgba(0, 0, 0, light ? 0.08 : 0.30 * Math.min(1, 0.3 + c.a))), c];
            const solid = c.a > 0.6;
            const up = Qt.tint(c, Qt.rgba(1, 1, 1, solid ? 0.20 : 0.05 * (c.a > 0 ? 1 : 0))), down = Qt.tint(c, Qt.rgba(t.deep.r, t.deep.g, t.deep.b, solid ? (light ? 0.10 : 0.24) : 0.12 * (c.a > 0 ? 1 : 0)));
            return [Qt.rgba(up.r, up.g, up.b, Math.min(1, c.a * (solid ? 1 : 1.25))), Qt.rgba(down.r, down.g, down.b, c.a)];
        },
        trim: trim
    })
    readonly property Component trim: Component { TileTrim {} }
    readonly property Component panel: Component { TilePanel {} }

    readonly property Component spaces: Component { SpaceTiles {} }
    readonly property Component tools: Component { ToolTiles { shell: Looks.bar } }
    readonly property Component load: Component { LoadTiles { shell: Looks.bar } }
    readonly property Component health: Component { HealthTiles { shell: Looks.bar } }
    readonly property Component system: Component { SystemTiles { shell: Looks.bar } }
    readonly property Component center: Component { CenterTiles { shell: Looks.bar } }
    readonly property Component preview: Component {
        Item {
            property bool on
            Row {
                anchors.centerIn: parent
                spacing: 7; scale: 0.82
                IsolaTile { plain: true; clickable: false }
                ShieldTile { plain: true; clickable: false; score: "97"; hue: Theme.level(0) }
                GearTile { plain: true; clickable: false }
            }
        }
    }
}

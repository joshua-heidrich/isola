// Glyphs: every value stands on a large drawing of what it is about, not beside
// a small one. The bar has no surface, islands are one calm pane.
import QtQuick
import "../theme"
import "../services"
import "../tiles/Tones.js" as Tones
QtObject {
    readonly property string label: "Glyphs"
    readonly property real spacing: 26
    readonly property real inset: 12         // signs are as high as the bar, islands start lower
    readonly property real collapsed: 22

    readonly property FontLoader a: FontLoader { source: "fonts/IsolaGrotesk-Regular.ttf" }
    readonly property FontLoader b: FontLoader { source: "fonts/IsolaGrotesk-Bold.ttf" }
    readonly property bool light: Theme.lightBase
    readonly property var skin: ({
        font: "Isola Grotesk", glyphic: true,
        islandRadius: 34, corner: 22,
        ground: light ? Theme.palette.themeBg ?? Theme.base : Qt.tint(Theme.base, Tones.alpha(Tones.make(Theme.accent, false, 0.7).top, 0.4)),
        card: Qt.rgba(Theme.cardInk.r, Theme.cardInk.g, Theme.cardInk.b, light ? 0.13 : 0.15),
        trim: trim
    })
    readonly property Component trim: Component { GlyphTrim {} }
    readonly property Component panel: Component { GlyphPanel {} }
    readonly property Component ground: Component { Veil {} }

    readonly property Component spaces: Component { SpaceGlyphs {} }
    readonly property Component tools: Component { ToolGlyphs { shell: Looks.bar } }
    readonly property Component load: Component { LoadGlyphs { shell: Looks.bar } }
    readonly property Component health: Component { HealthGlyphs { shell: Looks.bar } }
    readonly property Component system: Component { SystemGlyphs { shell: Looks.bar } }
    readonly property Component center: Component { CenterGlyphs { shell: Looks.bar } }
    readonly property Component preview: Component {
        Item {
            property bool on
            Repeater {
                model: ["chip", "shield", "cloud"]
                Item { required property string modelData; required property int index; x: (index - 1) * 58
                    Glyph { name: modelData; y: -4; size: 0.78; color: Theme.lightBase ? Theme.accent : Qt.tint(Theme.accent, "#20ffffff"); light: color; level: index < 2 ? 0.6 : -1; strength: 0.85 }
                    Figure { y: 10; size: 18; text: ["42", "97", "9°"][index]; color: Theme.text } }
            }
        }
    }
}

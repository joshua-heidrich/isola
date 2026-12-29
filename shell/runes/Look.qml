// Runes: lines of light on the wallpaper. Islands and sheets are a pane that
// thins out towards its foot, held by strokes that cross at the corners, with
// their rune large and faint behind the content. Surfaces have no edges; what
// is on glows in the middle and runs out to both sides.
import QtQuick
import "../theme"
import "../services"
import "../tiles/Tones.js" as Tones
QtObject {
    readonly property string label: "Runes"
    readonly property real spacing: 22
    readonly property real inset: 12         // signs are as high as the bar, islands start lower
    readonly property real collapsed: 999

    readonly property FontLoader a: FontLoader { source: "fonts/IsolaRune-Regular.ttf" }
    readonly property FontLoader b: FontLoader { source: "fonts/IsolaRune-Bold.ttf" }
    readonly property FontLoader c: FontLoader { source: "fonts/IsolaRuneText-Regular.ttf" }
    readonly property FontLoader d: FontLoader { source: "fonts/IsolaRuneText-Bold.ttf" }
    readonly property bool light: Theme.lightBase
    readonly property var skin: ({
        font: "Isola Rune Text", headFont: "Isola Rune",
        islandRadius: 14, corner: 8,
        // What is on is lit, not filled: the ink on it stays bright
        accentFg: light ? "#1c1206" : "#ffffff",
        dangerFg: light ? "#2a0500" : "#ffffff",
        ground: light ? Theme.palette.themeBg ?? Theme.base : Qt.tint(Theme.base, Tones.alpha(Tones.make(Theme.accent, false, 0.8).top, 0.18)),
        card: Qt.rgba(Theme.cardInk.r, Theme.cardInk.g, Theme.cardInk.b, 0.15),
        shade: (c, plate) => ["transparent", "transparent"],
        trim: trim
    })
    readonly property Component trim: Component { RuneTrim {} }
    readonly property Component panel: Component { RunePanel {} }
    readonly property Component ground: Component { Veil {} }

    readonly property Component spaces: Component { SpaceRunes {} }
    readonly property Component tools: Component { ToolRunes { shell: Looks.bar } }
    readonly property Component load: Component { LoadRunes { shell: Looks.bar } }
    readonly property Component health: Component { HealthRunes { shell: Looks.bar } }
    readonly property Component system: Component { SystemRunes { shell: Looks.bar } }
    readonly property Component center: Component { CenterRunes { shell: Looks.bar } }
    readonly property Component preview: Component {
        Item {
            property bool on
            Repeater {
                model: ["isola", "shield", "wheel"]
                Rune { required property string modelData; required property int index; name: modelData; x: (index - 1) * 56; size: 0.8; color: Theme.accent; strength: parent.on ? 1 : 0.75 }
            }
            RuneText { y: 1; text: "97"; size: 14; color: Theme.text }
        }
    }
}

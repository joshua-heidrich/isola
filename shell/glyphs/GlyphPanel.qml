// The ground of an island or a sheet: one calm pane, and its glyph far larger
// than the corner it lies in. It comes to rest while the island opens.
import QtQuick
import Quickshell.Widgets
import "../theme"
import "../tiles"
import "../tiles/Tones.js" as Tones
Item {
    id: panel
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius
    readonly property var t: Tones.make(Theme.accent, Theme.lightBase, 0.7)
    readonly property color tone: Theme.lightBase ? t.glow : t.hi
    // Names from Glyphs.js; two make one picture
    readonly property var art: ({ launcher: ["isola"], calendar: ["sheet"], weather: ["cloud", "sun"], media: ["note"], notifications: ["bell", "clapper"], capture: ["finder", "lens"],
        passwords: ["lock", "shackle"], net: ["wave0", "wave1", "wave2", "wave3"], bt: ["blue"], settings: ["gear"], power: ["mug"], activity: ["chip"], shortcuts: ["board"], system: ["shield"], speed: ["wave0", "wave1", "wave2", "wave3"] })[sign] ?? ["isola"]
    property real drawn: 0
    property real run: 0
    onOpenChanged: if (open) arrive.restart(); else drawn = 0
    Component.onCompleted: if (open) arrive.restart()
    ParallelAnimation { id: arrive
        NumberAnimation { target: panel; property: "drawn"; from: 0; to: 1; duration: 820; easing.type: Easing.OutCubic }
        SequentialAnimation { PauseAnimation { duration: 160 } NumberAnimation { target: panel; property: "run"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine } } }

    ClippingRectangle {
        anchors.fill: parent
        radius: panel.radius
        antialiasing: true
        color: panel.sheet ? Theme.sheetBg : Theme.bg
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Tones.alpha(panel.t.top, Theme.lightBase ? 0.55 : 0.50) }
                GradientStop { position: 1; color: Tones.alpha(panel.t.bottom, Theme.lightBase ? 0.55 : 0.34) }
            }
        }
        Item {
            readonly property real big: Math.min(9.5, Math.max(3.2, Math.min(panel.full.width, panel.full.height * 1.5) / 118))
            x: (panel.width - panel.full.width) / 2 + panel.full.width - 26 * big; y: 27 * big + 22 * (1 - panel.drawn)
            scale: big * (1.10 - 0.10 * panel.drawn); rotation: 5 * (1 - panel.drawn) - 7
            opacity: panel.drawn * (Theme.lightBase ? 0.26 : 0.21)
            Repeater { model: panel.art
                Glyph { required property string modelData; required property int index; name: modelData; color: panel.tone; light: panel.tone; foot: 0.05; run: panel.run
                    x: panel.sign === "weather" && index ? 13 : 0; y: panel.sign === "weather" && index ? -9 : 0 } }
        }
    }
    // The edge: light from above
    Rectangle { anchors.fill: parent; radius: panel.radius; color: "transparent"; antialiasing: true; border { width: 1; color: Tones.alpha(Theme.lightBase ? panel.t.mid : Theme.text, Theme.lightBase ? 0.35 : 0.10) } }
}

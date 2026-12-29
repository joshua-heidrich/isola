// The ground of an island or a sheet: a pane, the strokes that hold it, and
// its rune. When it opens the strokes are drawn from their middle outwards and
// a light runs once through the rune.
import QtQuick
import "../theme"
import "../tiles/Tones.js" as Tones
Item {
    id: panel
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius
    readonly property var t: Tones.make(Theme.accent, Theme.lightBase, 0.8)
    readonly property color ink: Theme.lightBase ? t.glow : Qt.tint(t.glow, "#33ffffff")
    readonly property string rune: ({ launcher: "isola", calendar: "orbit", weather: "sun", media: "disc", notifications: "bell", capture: "iris",
        passwords: "key", net: "tree", bt: "bind", settings: "wheel", power: "eye", activity: "ingwaz", shortcuts: "knot", system: "shield", speed: "waves" })[sign] ?? "isola"
    property real drawn: 0
    property real run: 0
    onOpenChanged: if (open) arrive.restart(); else drawn = 0
    Component.onCompleted: if (open) arrive.restart()
    ParallelAnimation { id: arrive
        NumberAnimation { target: panel; property: "drawn"; from: 0; to: 1; duration: 620; easing.type: Easing.OutCubic }
        SequentialAnimation { PauseAnimation { duration: 120 } NumberAnimation { target: panel; property: "run"; from: 0; to: 1; duration: 1300; easing.type: Easing.InOutSine } } }

    Rectangle {
        anchors.fill: parent
        radius: panel.radius
        color: panel.sheet ? Theme.sheetBg : Theme.bg
    }
    Rectangle {
        anchors.fill: parent
        radius: panel.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Tones.alpha(panel.t.deep, Theme.lightBase ? 0 : panel.sheet ? 0.5 : 0.42) }
            GradientStop { position: 1; color: Tones.alpha(panel.t.top, Theme.lightBase ? 0.25 : panel.sheet ? 0.22 : 0.10) }
        }
    }
    Item {
        width: panel.full.width; height: panel.full.height
        x: (panel.width - width) / 2
        opacity: panel.drawn
        // Its rune, close enough to run past the edge
        Rune {
            readonly property real big: Math.min(9, Math.max(3.4, Math.min(panel.full.width, panel.full.height * 1.5) / 105))
            name: panel.rune
            x: panel.full.width - 24 * big * (panel.rune === "orbit" ? 1.9 : 1); y: 25 * big
            size: big; color: panel.ink; light: panel.ink
            strength: Theme.lightBase ? 0.13 : 0.10; fade: 0.35
            rotation: 6 * (1 - panel.drawn)
        }
        Rune {
            readonly property real big: Math.min(9, Math.max(3.4, Math.min(panel.full.width, panel.full.height * 1.5) / 105))
            name: panel.rune; opacity: 0.4
            x: panel.full.width - 24 * big * (panel.rune === "orbit" ? 1.9 : 1); y: 25 * big
            size: big; color: "transparent"; strength: 0; light: panel.ink; run: panel.run
        }
        // The frame
        readonly property real m: 11
        readonly property real cx: width / 2
        readonly property real cy: height / 2
        readonly property real rx: (width / 2 - 3) * panel.drawn
        readonly property real ry: (height / 2 - 3) * panel.drawn
        readonly property color line: Tones.alpha(panel.ink, 0.62)
        Stroke { x0: parent.cx - parent.rx; x1: parent.cx + parent.rx; y0: parent.m; y1: y0; color: parent.line }
        Stroke { x0: parent.cx - parent.rx; x1: parent.cx + parent.rx; y0: parent.height - parent.m; y1: y0; color: parent.line }
        Stroke { y0: parent.cy - parent.ry; y1: parent.cy + parent.ry; x0: parent.m; x1: x0; color: parent.line }
        Stroke { y0: parent.cy - parent.ry; y1: parent.cy + parent.ry; x0: parent.width - parent.m; x1: x0; color: parent.line }
        Rune { name: "gem"; x: parent.cx; y: parent.m; size: 0.75; color: panel.ink; fade: 1 }
        Rune { name: "gem"; x: parent.cx; y: parent.height - parent.m; size: 0.75; color: panel.ink; fade: 1 }
        Repeater { model: 4
            Rune { required property int index; name: "gem"; size: 0.42; fade: 1; color: panel.ink; strength: 0.9 * panel.drawn
                x: index % 2 ? parent.width - parent.m : parent.m; y: index > 1 ? parent.height - parent.m : parent.m } }
    }
}

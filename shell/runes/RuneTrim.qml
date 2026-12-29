// A surface among the runes (theme/Plate.qml): no edge. Quiet ones are a breath
// of the accent over a thread; what is on glows from its middle, between two
// threads. Round ones wear a ring.
import QtQuick
import "../theme"
import "../tiles"
import "../tiles/Tones.js" as Tones
Item {
    id: trim
    property Item plate
    readonly property color c: plate?.color ?? "transparent"
    readonly property real on: plate?.strong ?? 0
    readonly property string kind: plate?.kind ?? ""
    readonly property bool disc: plate?.disc ?? false
    readonly property color line: on > 0 ? c : Theme.accent
    readonly property real a: c.a
    visible: a > 0

    // The body: densest in the middle, nothing at both ends
    Rectangle {
        visible: !trim.disc && trim.kind !== "fill"
        anchors.fill: parent
        radius: trim.plate?.radius ?? 0
        readonly property real k: trim.a * (1 - 0.56 * trim.on)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Tones.alpha(trim.c, 0.12 * trim.a) }
            GradientStop { position: 0.28; color: Tones.alpha(trim.c, 0.85 * trim.a * (1 - 0.56 * trim.on)) }
            GradientStop { position: 0.72; color: Tones.alpha(trim.c, 0.85 * trim.a * (1 - 0.56 * trim.on)) }
            GradientStop { position: 1; color: Tones.alpha(trim.c, 0.12 * trim.a) } }
    }
    // The filled part of a track runs up to a bright edge
    Rectangle {
        visible: trim.kind === "fill"
        anchors.fill: parent
        radius: trim.plate?.radius ?? 0
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Tones.alpha(trim.c, 0.10 * trim.a) }
            GradientStop { position: 1; color: Tones.alpha(trim.c, 0.62 * trim.a) } }
        Stroke { visible: parent.height > 20 && parent.width > 24; x0: parent.width - Math.max(3, 0.3 * (Math.min(parent.radius, parent.height / 2) - 8)); x1: x0; y0: 7; y1: parent.height - 7; w: 2; color: Qt.tint(trim.line, "#80ffffff") }
    }
    Item {
        visible: !trim.disc && trim.kind !== "fill" && trim.height > 20
        anchors.fill: parent
        readonly property real pad: Math.min(26, 0.14 * width)
        Stroke { x0: parent.pad; x1: trim.width - parent.pad; y0: trim.height - 1.2; y1: y0; w: 1.1 + 0.5 * trim.on; color: Tones.alpha(trim.line, 0.38 + 0.62 * trim.on) }
        Stroke { visible: trim.on > 0; x0: parent.pad; x1: trim.width - parent.pad; y0: 1.2; y1: y0; w: 1.6; color: Tones.alpha(trim.line, trim.on) }
        Rune { visible: trim.on > 0 && trim.width > 90; name: "gem"; size: 0.55; x: trim.width / 2; y: trim.height - 1.2; color: trim.line; strength: trim.on; fade: 1 }
    }
    Item {
        visible: trim.disc
        x: trim.width / 2; y: trim.height / 2
        Glow { r: trim.width * 0.62; color: trim.c; core: trim.on > 0 ? 0.62 * trim.on : 1.2 * trim.a }
        Rune { visible: trim.width > 24; name: "rim"; size: trim.width / 56; rotation: 40; color: trim.line; strength: 0.4 + 0.6 * trim.on; fade: 0.8 }
    }
}

// =============================================================================
// Speed test scene: one number as large as the desk, and one thread from edge to
// edge. Its left half is spun while downloading, the right half while uploading,
// high where it is fast; the two results stand on it.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property real side: 0.075 * w
    readonly property var lane: d.phase === "up" ? d.upLane : d.downLane
    readonly property bool live: d.running
    function speed(v) { return v <= 0 ? "0" : v < 10 ? v.toFixed(1) : String(Math.round(v)); }

    Keys.onReturnPressed: if (!d.running) d.startRun()
    Keys.onEnterPressed: if (!d.running) d.startRun()

    property real value: live ? (lane.samples[lane.samples.length - 1] ?? 0) : lane.peak
    Behavior on value { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

    // ---- What it is doing ----
    Flight {
        id: hero
        x: s.side - 6; y: 190
        width: sign.implicitWidth; height: sign.implicitHeight
        Word { id: sign; text: "󰓅"; size: 170; font.letterSpacing: 0 }
    }
    Rise {
        x: s.side + 250; y: 196; width: 1800; height: 190
        depth: 1.4
        Morph { text: s.d.phase === "down" ? "Download" : s.d.phase === "up" ? "Upload" : s.d.failed ? "No answer" : s.d.stopped ? "Stopped" : "Measured"; color: s.d.failed ? Theme.danger : Theme.text; font { family: Theme.font; pixelSize: 100; weight: Font.ExtraBold; letterSpacing: -4 } }
        Word { y: 134; text: s.d.running ? s.d.left + " seconds left" : s.d.failed ? "Is the network up?" : s.d.stopped ? "Not measured to the end" : "At " + s.d.finishedAt + ", against fast.com"; size: 36; dim: true }
    }
    Rise {
        x: s.w - s.side - width; y: 214
        Sign { glyph: s.d.running ? "󰓛" : "󰑐"; label: s.d.running ? "Stop" : "Again"; size: 110; labelSize: 36; onClicked: s.d.running ? s.d.stopRun() : s.d.startRun() }
    }

    // ---- The number of the moment ----
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 480; width: number.implicitWidth; height: 520
        depth: 2
        Word { id: number; y: -90; text: s.speed(s.value); size: 620; tone: s.d.failed ? Theme.danger : Theme.text }
        Word { anchors { left: number.right; leftMargin: 40; bottom: parent.bottom; bottomMargin: 36 } text: "Mbit/s"; size: 60; dim: true }
    }

    // ---- The thread ----
    component Half: Item {
        id: half
        property var lane: null
        property bool live: false
        property string name
        property string glyph
        readonly property var pts: [0, ...lane.samples]
        readonly property int slots: s.d.phaseSeconds
        property real top0: Math.max(100, s.d.fullScale)
        Behavior on top0 { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        property real run: lane.samples.length / slots
        Behavior on run { NumberAnimation { duration: 1000 } }
        function px(i) { return i / slots * width; }
        function py(v) { return 210 - 190 * Math.min(1, v / top0); }
        readonly property string line: {
            const p = pts.map((v, i) => ({ x: px(i), y: py(v) }));
            if (p.length < 2) return "M 0 210 L 1 210";
            let t = "M " + p[0].x + " " + p[0].y;
            for (let i = 0; i < p.length - 1; i++) {
                const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], e = p[Math.min(p.length - 1, i + 2)];
                t += " C " + (b.x + (c.x - a.x) / 6) + " " + (b.y + (c.y - a.y) / 6) + " " + (c.x - (e.x - b.x) / 6) + " " + (c.y - (e.y - b.y) / 6) + " " + c.x + " " + c.y;
            }
            return t;
        }
        height: 420
        Item {
            width: half.run * half.width; height: 260
            clip: true
            visible: half.lane.samples.length > 0
            Shape {
                width: half.width; height: 260
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: half.live ? Theme.accent : Theme.text; strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: half.line } }
            }
        }
        Hoop { x: half.run * half.width - 6; y: half.py(half.lane.samples[half.lane.samples.length - 1] ?? 0) - 6; width: 12; height: 12; tone: half.live ? Theme.accent : Theme.text; visible: half.lane.samples.length > 0; Behavior on y { NumberAnimation { duration: 1000 } } }
        // the way it still has
        Rectangle { x: half.lane.samples.length > 0 ? half.run * half.width + 22 : 0; y: 208; width: Math.max(0, half.width - x); height: 5; radius: 3; color: Theme.trace(Theme.text, 0.25) }
        Row {
            y: 276
            spacing: 24
            Word { anchors.verticalCenter: parent.verticalCenter; text: half.glyph; size: 60; dim: half.lane.samples.length === 0 }
            Word { anchors.verticalCenter: parent.verticalCenter; text: half.lane.samples.length > 0 ? s.speed(half.lane.peak) : "–"; size: 84; dim: half.lane.samples.length === 0 }
            Word { anchors.verticalCenter: parent.verticalCenter; text: half.lane.samples.length > 0 ? half.name + ", " + s.speed(half.lane.average) + " on average" : half.name; size: 32; dim: true }
        }
    }
    Rise {
        x: s.side; y: 1130; width: 0.5 * (s.w - 2 * s.side) - 40; height: 420
        Half { width: parent.width; lane: s.d.downLane; live: s.d.phase === "down"; name: "Download"; glyph: "󰇚" }
    }
    Rise {
        x: 0.5 * s.w + 40; y: 1130; width: 0.5 * (s.w - 2 * s.side) - 40; height: 420
        Half { width: parent.width; lane: s.d.upLane; live: s.d.phase === "up"; name: "Upload"; glyph: "󰕒" }
    }
}

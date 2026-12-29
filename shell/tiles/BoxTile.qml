// The software: a parcel with the number of updates that wait. Under the
// pointer it opens and shows what a click does: the arrow of an update, or
// pause, go on, restart, try again. While an update or an audit runs the box
// stands open, the tile grows for a word and the steps, and fills up.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property string mode: "current"      // available current running paused restart failed unknown
    property string label: ""            // on the box
    property bool busy: false
    property bool waiting: false         // for a password
    property bool pausable: false
    property string activity: ""
    property string count: ""
    property int steps: 0
    property int step: 0
    property real progress: 0
    property bool filling: busy || mode === "paused"

    readonly property string action: mode === "running" ? (pausable ? "pause" : "") : mode === "restart" ? "turn"
        : busy ? "" : ({ available: "down", paused: "play", failed: "turn" })[mode] ?? ""
    readonly property bool wide: busy || steps > 0
    property real grown: wide ? 1 : 0
    Behavior on grown { Spring { kind: "smooth" } }
    readonly property real room: Math.max(word.implicitWidth + (count !== "" ? tally.implicitWidth + 9 : 0), dots.implicitWidth, 40)
    width: 68 + grown * (room + 20)

    property real open: hovered || busy ? 1 : 0
    Behavior on open { Spring { kind: "pop" } }
    readonly property bool dropping: busy && !waiting || action === "down" && live > 0.4
    property real drop: 0
    SequentialAnimation on drop {
        running: tile.dropping; loops: Animation.Infinite
        onStopped: tile.drop = 0
        NumberAnimation { from: 0; to: 1; duration: 900; easing.type: Easing.InOutCubic }
        PauseAnimation { duration: tile.busy ? 700 : 250 }
    }
    // The tile fills from the left, its front edge lit
    Item {
        width: tile.width * Math.max(0, tile.progress); height: 52; clip: true
        opacity: tile.filling ? 1 : 0
        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Rectangle { width: parent.width; height: 52; gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Tones.alpha(tile.t.mid, 0.25) } GradientStop { position: 1; color: Tones.alpha(tile.t.mid, 0.8) } } }
        Rectangle { anchors.right: parent.right; width: 1.5; height: 52; color: tile.t.glow; opacity: 0.8 }
    }
    Layer {
        depth: -0.6
        Vec { d: "M16 18L4 -8H64L52 18Z"; a: Tones.alpha(tile.t.glow, 0); b: Tones.alpha(tile.t.glow, 0.75); y0: -4; y1: 18; opacity: tile.open }
    }
    Layer {
        depth: 0.1
        Vec { opacity: !tile.dropping ? 0 : tile.drop < 0.85 ? Math.min(1, tile.drop * 5) : (1 - tile.drop) / 0.15; y: -16 + 22 * tile.drop
            d: "M34 13L26.5 5.5H31V-3H37V5.5H41.5Z"; a: tile.t.ink }
    }
    Layer {
        depth: 0.5
        // A design can bring a crate of its own; it gets `tile` and follows `open`
        Loader { active: !!tile.dress.box; sourceComponent: tile.dress.box ?? null; onLoaded: item.tile = tile }
        Item {
            visible: !tile.dress.box
            Rectangle { x: 10; y: 14; width: 48; height: 8; color: tile.t.deep }
            Vec { d: "M9 18H59V50a4 4 0 0 1 -4 4H13a4 4 0 0 1 -4 -4Z"; a: tile.t.mid; b: tile.t.lo; y0: 18; y1: 52 }
            Rectangle { x: 29; y: 18; width: 10; height: 36; color: tile.t.hi; opacity: 0.35 }
            Rectangle { x: 9; y: 18; width: 50; height: 1.2; color: tile.t.hi }
            // Flaps, hinged at the outer edges
            Vec { d: "M7.5 10.5H33.4V18.6H9Z"; a: tile.t.glow; b: tile.t.hi; y0: 9; y1: 19
                transform: Rotation { origin.x: 9; origin.y: 18; angle: -112 * tile.open } }
            Vec { d: "M60.5 10.5H34.6V18.6H59Z"; a: tile.t.glow; b: tile.t.hi; y0: 9; y1: 19
                transform: Rotation { origin.x: 59; origin.y: 18; angle: 112 * tile.open } }
        }
    }
    // On the front: the number, or the sign of the state. An action other than
    // the arrow takes its place under the pointer
    component Sign: Vec { property bool on; opacity: on ? 1 : 0; scale: on ? 1 : 0.6; w: 3.4; x: 34; y: 35
        Behavior on opacity { NumberAnimation { duration: 160 } } Behavior on scale { Spring { kind: "pop" } } }
    readonly property bool acting: hovered && action !== "" && action !== "down"
    readonly property string sign: acting ? action : mode === "current" ? "check" : mode === "failed" ? "alert"
        : mode === "paused" ? "pause" : mode === "restart" && label === "" ? "turn" : label !== "" ? "" : "blank"
    Layer {
        id: front
        depth: 1
        SequentialAnimation on opacity { running: tile.waiting; loops: Animation.Infinite; onStopped: front.opacity = 1
            NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutQuad } NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad } }
        Num { x: 34; y: 34.5; text: tile.label; color: tile.t.ink; size: 20; opacity: tile.sign === "" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Sign { on: tile.sign === "check"; d: "M-8 0L-2.5 5.5L8 -6"; line: tile.t.ink }
        Sign { on: tile.sign === "pause"; d: "M-4.2 -6V6M4.2 -6V6"; line: tile.t.ink; w: 4.4 }
        Sign { on: tile.sign === "alert"; d: "M0 -8V1.5M0 7.4V7.5"; line: tile.t.ink; w: 4 }
        Sign { on: tile.sign === "blank"; d: "M-6 0H6"; line: tile.t.sub }
        Vec { x: 34; y: 35; d: "M-5 -8L8.5 0L-5 8Z"; a: tile.t.ink; opacity: tile.sign === "play" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Sign { on: tile.sign === "turn"; d: "M7.6 -1.6A7.8 7.8 0 1 0 6.4 4.4M8.6 -8V-1.4H2"; line: tile.t.ink; w: 3; rotation: 60 * tile.live }
    }
    // ---- What is going on ----
    Item {
        x: 76; width: Math.max(0, tile.width - 82); height: 52; clip: true
        opacity: Math.max(0, 2 * tile.grown - 1)
        Text { id: word; y: tile.steps > 0 ? 7 : 0; height: tile.steps > 0 ? 24 : 52; verticalAlignment: Text.AlignVCenter
            property string last; readonly property string now: tile.busy ? tile.activity : tile.mode === "restart" ? "Restart" : tile.mode === "failed" ? "Failed" : "Paused"
            onNowChanged: if (tile.wide) last = now
            Component.onCompleted: last = now
            text: last; color: tile.t.ink; font { family: Theme.font; pixelSize: 16; weight: Font.ExtraBold } }
        Text { id: tally; x: word.implicitWidth + 9; y: word.y; height: word.height; verticalAlignment: Text.AlignVCenter
            text: tile.count; color: tile.t.sub; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
        Row { id: dots; y: 35; spacing: 5; visible: tile.steps > 0
            Repeater { model: tile.steps
                Rectangle { required property int index; width: index === tile.step ? 16 : 6; height: 6; radius: 3
                    color: index <= tile.step ? tile.t.glow : Tones.alpha(tile.t.hi, 0.35)
                    Behavior on width { Spring { kind: "snappy" } } Behavior on color { ColorAnimation { duration: 260 } } } } }
    }
}

// =============================================================================
// Bar pill that groups several Seg/Sep children in one rounded capsule.
// A filled edge segment forms the pill cap itself (no outer padding on that
// side). `present` fades and scales the pill in and out instead of a hard
// show/hide - trigger pills that hide behind their island override opacity
// directly and stay laid out.
// The hover light lies on what a click would hit, not on the whole pill: the
// Hotspot under the pointer reports itself in `spot`, and the light takes its
// place and springs from one to the next. Where the pill goes on it ends in a
// straight line that sheds a little light (EdgeSpill), where the pill ends it has the pill's own round cap.
// Beside the selection it fills the corners up to that capsule's round side.
// With `glide`, the selection is one accent capsule that springs from
// segment to segment (like an iOS segmented control) instead of each
// selected segment painting its own fill: point `selected` at the selected
// Seg (null when the selection is elsewhere) and give the Segs
// paintFill: false.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: grp

    default property alias content: grpRow.data
    // Optional decoration behind the segments, spanning the whole capsule
    // (the system pill's watermark gear lives here)
    property alias backdrop: backdropSlot.data
    property bool present: true
    property bool glide: false
    readonly property rect selection: thumb.visible
        ? Qt.rect(x + thumb.x, y + thumb.y, thumb.width, thumb.height) : Qt.rect(0, 0, 0, 0)
    // false when the contents already animate their own widths (center pill):
    // easing on top of that lags behind, and labels spill over the edge
    property bool easeWidth: true
    property Item selected: null
    property Item spot: null        // the Hotspot under the pointer
    readonly property real edgeLeft: leftFilled ? 0 : 8
    readonly property real edgeRight: rightFilled ? 0 : 8

    // How much of a segment's label the capsule covers right now (0..1,
    // faded with the capsule). Bind a Seg's fg to it to invert the label
    // as the capsule passes over it, like an iOS segmented control.
    function coverage(seg) {
        if (!glide || !seg || !thumb.target) return 0;
        const mid = grpRow.x + seg.x + seg.width / 2;
        const half = Math.max(1, seg.labelWidth / 2);
        const l = Math.max(mid - half, thumb.x);
        const r = Math.min(mid + half, thumb.x + thumb.width);
        return Math.max(0, Math.min(1, (r - l) / (2 * half))) * thumb.opacity;
    }
    // base -> on, by t
    function ink(base, on, t) {
        return Theme.clearType ? Theme.blend(base, on, t) : Qt.tint(base, Qt.rgba(on.r, on.g, on.b, t));
    }

    // Is the outermost visible segment on a side filled (selected)?
    // Then the outer breathing room collapses on that side, so the fill
    // reaches the pill border exactly. (Zero-width children are the
    // Repeaters themselves, not real segments.)
    readonly property bool leftFilled: {
        const kids = grpRow.children;
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i];
            if (!c.visible || c.width === 0) continue;
            return c.segBg !== undefined && c.segBg.a > 0;
        }
        return false;
    }
    readonly property bool rightFilled: {
        const kids = grpRow.children;
        for (let i = kids.length - 1; i >= 0; i--) {
            const c = kids[i];
            if (!c.visible || c.width === 0) continue;
            return c.segBg !== undefined && c.segBg.a > 0;
        }
        return false;
    }

    // Milk: 0 while the box of an island stands in for its ground (Bar.qml, Slot)
    property real pane: 1

    radius: 999
    color: Theme.milk ? Qt.alpha(Theme.bg, Theme.bg.a * pane) : Theme.bg
    implicitHeight: grpRow.implicitHeight
    // A little breathing room at the outer left/right edges - except
    // next to a filled edge segment, which forms the pill cap itself
    implicitWidth: grpRow.implicitWidth
        + edgeLeft + edgeRight
    Behavior on implicitWidth { enabled: grp.easeWidth; NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

    visible: present || opacity > 0
    opacity: present ? 1 : 0
    scale: present ? 1 : 0.9
    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    Item {
        id: backdropSlot
        anchors.fill: parent
    }

    // ---- The light ----
    // Position of something inside the pill, following every move on the way
    function within(item) {
        let x = 0;
        for (let i = item; i && i !== grp; i = i.parent) x += i.x;
        return x;
    }
    // Width of a spot; the last one runs to the pill's own edge, which layout
    // rounding or a pill still growing puts a little off
    function reach(item, w) {
        const gap = width - within(item) - w;
        return gap < 2 ? w + gap : w;
    }
    // Corner of something in the pill, by its distance to that end of it:
    // the full cap at the end, none further in, and on the way always inside
    // the outline
    function cap(gap) { return Math.max(0, height / 2 - Math.max(0, gap)); }
    // The pointer is on the selected segment, which has a light of its own
    readonly property bool onThumb: glide && selected !== null && spot !== null && spot.segment === selected
    HoverGlow {
        id: light
        // The last spot, kept while the light goes out
        property Item target: null
        property bool gliding: false
        // The segment it is on was just chosen: it goes out in the shape of the capsule
        // that comes there, or its corners would look out behind it
        readonly property bool taken: Theme.milk && grp.glide && target !== null && target.segment === grp.selected

        anchors.fill: undefined
        // Next to the selection it runs on below the capsule, so it ends at
        // the capsule's round side and not a little before it
        function tuck(side) {
            const t = target, s = grp.selected;
            if (!grp.glide || !t || !s || t.segment === s) return 0;
            const l = grpRow.x + s.x, x = grp.within(t);
            const gap = side < 0 ? x - l - s.width : l - x - t.width;
            return Math.abs(gap) < 4 ? gap + s.width / 2 : 0;
        }
        property real tuckLeft: tuck(-1)
        property real tuckRight: tuck(1)
        // (on its way to another spot the two ends below move, once: with a spring of its own the end at the
        // capsule would only set out when this one has arrived)
        Behavior on tuckLeft { enabled: light.opacity > 0.05 && !light.gliding; Spring { kind: "snappy" } }
        Behavior on tuckRight { enabled: light.opacity > 0.05 && !light.gliding; Spring { kind: "snappy" } }
        readonly property real begin: target ? grp.within(target) - tuckLeft : 0
        readonly property real end: target ? begin + grp.reach(target, target.width - target.cut) + tuckLeft + tuckRight : 0
        property real from: taken ? thumb.x : begin < 2 ? 0 : begin
        property real to: taken ? thumb.x + thumb.width : end > grp.width - 2 ? grp.width : end
        // (a spring may swing beyond the pill, what it moves may not)
        x: Math.max(0, from)
        width: Math.max(0, Math.min(grp.width, to) - x)
        height: grp.height
        radius: 0
        topLeftRadius: taken ? height / 2 : grp.cap(x)
        bottomLeftRadius: topLeftRadius
        topRightRadius: taken ? height / 2 : grp.cap(grp.width - x - width)
        bottomRightRadius: topRightRadius
        watch: grp
        offset: x
        aimed: grp.spot !== null && grp.spot.lights && !grp.onThumb
        rest: 0.17
        color: !Theme.milk ? "transparent" : target && target.tone.a > 0 ? Theme.dye(target.tone) : Theme.hoverOn(grp)
        // (quickly: it has its new color before it comes to the next one)
        Behavior on color { enabled: light.gliding; ColorAnimation { duration: 70; easing.type: Easing.OutCubic } }
        EdgeSpill { side: -1; strength: 0.6 * light.level(0); room: light.x - grp.height / 2 }
        EdgeSpill { side: 1; strength: 0.6 * light.level(light.width); room: grp.width - light.x - light.width - grp.height / 2 }
        Behavior on from { enabled: light.gliding; Spring { kind: "snappy" } }
        Behavior on to { enabled: light.gliding; Spring { kind: "snappy" } }
        Timer { id: lightGlide; interval: Theme.springs.snappy.ms; onTriggered: light.gliding = false }
    }
    onSpotChanged: {
        if (!spot || !spot.lights || spot === light.target) return;
        if (Theme.milk && glide && spot.segment === selected) return;      // it goes out where it is, and does not slip under the capsule
        light.gliding = light.target !== null && light.opacity > 0.3;
        if (light.gliding) lightGlide.restart();
        light.target = spot;
    }

    // ---- Gliding selection capsule ----
    Rectangle {
        id: thumb
        readonly property int glassRole: Plate.Control
        // The last selected segment. When the selection leaves this pill
        // the capsule shrinks away where it was instead of jumping.
        property Item target: null
        // Glide only while travelling between two segments; otherwise the
        // capsule tracks its segment directly (that one animates its own
        // width) and appears in place
        property bool gliding: false

        visible: grp.glide && opacity > 0
        x: target ? grpRow.x + target.x : 0
        y: target ? grpRow.y + target.y : 0
        width: target ? target.width : 0
        height: target ? target.height : 0
        radius: 999                  // a whole capsule wherever it is: a state, not a target
        color: Theme.fill
        opacity: grp.selected ? 1 : 0
        scale: grp.selected ? 1 : 0.8
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Behavior on scale { Spring { kind: "snappy" } }
        Behavior on x { enabled: thumb.gliding; Spring { kind: "snappy" } }
        Behavior on width { enabled: thumb.gliding; Spring { kind: "snappy" } }

        // On the filled segment the light is white, like on every accent fill,
        // and has the capsule's shape
        HoverGlow {
            watch: grp
            offset: thumb.x
            onAccent: true
            aimed: grp.onThumb
        }
        Timer {
            id: glideEnd
            interval: Theme.springs.snappy.ms
            onTriggered: thumb.gliding = false
        }
    }
    // The initial selection can be bound before this pill completes
    Component.onCompleted: if (grp.selected) thumb.target = grp.selected
    Connections {
        target: grp
        function onSelectedChanged() {
            if (!grp.selected) return;
            thumb.gliding = thumb.target !== null && thumb.opacity > 0.5;
            if (thumb.gliding) glideEnd.restart();
            thumb.target = grp.selected;
        }
    }

    Row {
        id: grpRow
        x: grp.edgeLeft
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Behavior on x { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
    }
}

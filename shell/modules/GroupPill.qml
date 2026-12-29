// =============================================================================
// Bar pill that groups several Seg/Sep children in one rounded capsule.
// A filled edge segment forms the pill cap itself (no outer padding on that
// side). `present` fades and scales the pill in and out instead of a hard
// show/hide - trigger pills that hide behind their island override opacity
// directly and stay laid out.
// The hover light lies on what a click would hit, not on the whole pill: the
// Hotspot under the pointer reports itself in `spot`, and the light takes its
// place and springs from one to the next. Where the pill goes on it ends in a
// straight line, where the pill ends it has the pill's own round cap.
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
        return Qt.tint(base, Qt.rgba(on.r, on.g, on.b, t));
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

    radius: 999
    color: Theme.bg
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
    HoverGlow {
        id: light
        // The last spot, kept while the light goes out
        property Item target: null
        property bool gliding: false

        anchors.fill: undefined
        x: target ? grp.within(target) : 0
        width: target ? grp.reach(target, target.width - target.cut) : 0
        height: grp.height
        radius: 0
        topLeftRadius: grp.cap(x)
        bottomLeftRadius: topLeftRadius
        topRightRadius: grp.cap(grp.width - x - width)
        bottomRightRadius: topRightRadius
        watch: grp
        offset: x
        aimed: grp.spot !== null
        rest: 0.17
        Behavior on x { enabled: light.gliding; Spring { kind: "snappy" } }
        Behavior on width { enabled: light.gliding; Spring { kind: "snappy" } }
        Timer { id: lightGlide; interval: Theme.springs.snappy.ms; onTriggered: light.gliding = false }
    }
    onSpotChanged: {
        if (!spot || spot === light.target) return;
        light.gliding = light.target !== null && light.opacity > 0.3;
        if (light.gliding) lightGlide.restart();
        light.target = spot;
    }

    // ---- Gliding selection capsule ----
    Rectangle {
        id: thumb
        // The last selected segment. When the selection leaves this pill
        // the capsule shrinks away where it was instead of jumping.
        property Item target: null
        // Glide only while travelling between two segments; otherwise the
        // capsule tracks its segment directly (that one animates its own
        // width) and appears in place
        property bool gliding: false

        visible: grp.glide && opacity > 0
        // As far as a click on the segment reaches, cut like the light
        x: target ? grp.within(target.hotspot) : 0
        y: target ? grpRow.y + target.y : 0
        width: target ? grp.reach(target.hotspot, target.hotspot.width) : 0
        height: target ? target.height : 0
        topLeftRadius: grp.cap(x)
        bottomLeftRadius: topLeftRadius
        topRightRadius: grp.cap(grp.width - x - width)
        bottomRightRadius: topRightRadius
        color: Theme.accent
        opacity: grp.selected ? 1 : 0
        scale: grp.selected ? 1 : 0.8
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Behavior on scale { Spring { kind: "snappy" } }
        Behavior on x { enabled: thumb.gliding; Spring { kind: "snappy" } }
        Behavior on width { enabled: thumb.gliding; Spring { kind: "snappy" } }

        // On the filled segment the light is white, like on every accent fill
        HoverGlow {
            watch: grp
            offset: thumb.x
            topLeftRadius: thumb.topLeftRadius
            bottomLeftRadius: thumb.topLeftRadius
            topRightRadius: thumb.topRightRadius
            bottomRightRadius: thumb.topRightRadius
            onAccent: true
            aimed: grp.spot !== null && grp.spot.segment === thumb.target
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

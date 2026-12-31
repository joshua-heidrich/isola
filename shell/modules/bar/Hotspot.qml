// =============================================================================
// One thing to click in a bar pill. It takes the click and gives the pill's
// light its shape (GroupPill.spot), so what lights up is what a click hits.
// As a child of a segment it reaches to the divider or halfway to the next
// segment, and at the ends of the pill to its very edge: there is no dead
// room between two of them.
// =============================================================================
import QtQuick

MouseArea {
    id: spot

    property bool lights: true      // false: what is here shows the hover itself
    // Milk: a click here does something right away. The light is not a chip then but dyed in this color, and
    // one sees through the type on it
    property color tone: "transparent"
    // The light ends this much earlier: something with a cue of its own lies
    // over the rest
    property real cut: 0
    // The segment this belongs to, among its neighbours in the pill's row
    property Item segment: parent
    readonly property Item pill: {
        let p = parent;
        while (p && p.spot === undefined) p = p.parent;
        return p;
    }

    // Room to the next one on a side (-1 left, 1 right)
    function room(side) {
        const row = segment?.parent, kids = row ? row.children : [];
        let near = null, past = false;
        for (let i = 0; i < kids.length; i++) {
            const k = kids[i];
            if (k === segment) { if (side < 0) break; past = true; continue; }
            if (!k.visible || k.width === 0 || (side > 0 && !past)) continue;     // hidden, or a Repeater itself
            near = k;
            if (side > 0) break;
        }
        if (!near) return side < 0 ? pill?.edgeLeft ?? 0 : pill?.edgeRight ?? 0;
        const gap = side < 0 ? segment.x - near.x - near.width : near.x - segment.x - segment.width;
        return Math.max(0, near.divider ? gap + near.width / 2 : gap / 2);
    }

    anchors.fill: parent
    anchors.leftMargin: -room(-1)
    anchors.rightMargin: -room(1)
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onContainsMouseChanged: {
        if (!pill) return;
        if (containsMouse) pill.spot = spot;
        else if (pill.spot === spot) pill.spot = null;
    }
}

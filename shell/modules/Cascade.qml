// =============================================================================
// The way content arrives in an opening island: the children of a layout
// rise into place one after the other, a few milliseconds apart. Only a
// translation - nothing is laid out again, opacities stay with their owners.
// IslandPanel has one built in: set `cascade` to the layout to be staggered.
// =============================================================================
import QtQuick
import Quickshell

Scope {
    id: cas

    property Item target: null
    property real travel: 16            // px each child rises
    readonly property int length: 190   // ms a child is on its way
    property int gap: 0                 // ms between two children
    property real clock: 1000           // ms since the start; past the end at rest

    property var movers: []
    Component {
        id: mover
        Translate {
            property int order: 0
            readonly property real t: Math.min(1, Math.max(0, (cas.clock - order * cas.gap) / cas.length))
            y: cas.travel * Math.pow(1 - t, 3)
        }
    }

    // Everything one step below its place; call run() once the box moves
    function arm() {
        run.stop();
        if (!target) return;
        const seen = new Map(movers.map(m => [m.item, m.move]));
        const list = [];
        for (const c of target.children) {
            if (!c.visible || c.height <= 0) continue;
            let m = seen.get(c);
            if (!m) {
                if (c.transform.length > 0) continue;   // moves by itself
                m = mover.createObject(c);
                c.transform = [m];
            }
            m.order = list.length;
            list.push({ item: c, move: m });
        }
        movers = list;
        gap = Math.min(24, 130 / Math.max(1, list.length));
        clock = 0;
    }
    function start() { if (target) run.restart(); }

    NumberAnimation {
        id: run
        target: cas
        property: "clock"
        from: 0
        to: cas.length + 140
        duration: cas.length + 140
    }
}

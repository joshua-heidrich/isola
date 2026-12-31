pragma Singleton
import QtQuick
import Quickshell

// =============================================================================
// One clock for everything that glides without end (the graphs, Spark.qml).
// All of it moves in the same frame, because a sheet of glass is drawn whole
// for each of them, and only as often as its fastest rider can be seen to move.
// =============================================================================
Singleton {
    id: root

    property var riders: []             // [{ rate, step(dt) }]
    property real rate: 0               // times a second, as the fastest one asks
    function join(r) { riders = [...riders.filter(o => o !== r), r]; pace(); }
    function leave(r) { riders = riders.filter(o => o !== r); pace(); }
    function pace() { rate = riders.reduce((m, r) => Math.max(m, r.rate), 0); }

    FrameAnimation {
        property real due: 0
        running: root.riders.length > 0
        onRunningChanged: due = 0
        onTriggered: {
            // (whole frames, so that the steps are even)
            due += Math.min(frameTime, 0.25);
            if (due < 1 / root.rate - 0.5 * frameTime) return;
            const dt = due;
            due = 0;
            for (const r of root.riders) r.step(dt);
        }
    }
}

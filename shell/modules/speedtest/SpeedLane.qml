// One direction of the speed test: its worker process and what it has read
// so far. Each direction has a process of its own, because a stopped worker
// takes up to a second to end - on a shared one, the end of the download
// would look like the upload failing.
import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"

Scope {
    id: lane

    property string direction: "down"
    property var samples: []         // Mbit/s, one per second
    readonly property real peak: samples.reduce((a, b) => Math.max(a, b), 0)
    readonly property real average: samples.length > 0 ? samples.reduce((a, b) => a + b, 0) / samples.length : 0
    property bool active: false      // measuring; readings count only now
    signal died()

    function reset() { samples = []; }
    function start() {
        active = true;
        worker.running = true;       // waits for a worker that is still ending
    }
    function stop() {
        active = false;
        if (!worker.running) return;
        worker.ending = true;
        worker.running = false;
    }

    Process {
        id: worker
        property bool ending: false  // told to stop: its exit is no failure
        command: [Theme.scripts + "/network-speedtest.sh", lane.direction]
        stdout: SplitParser {
            onRead: data => {
                const v = parseFloat(data.trim());
                if (lane.active && !worker.ending && isFinite(v)) lane.samples = [...lane.samples, v];
            }
        }
        onExited: {
            if (ending) { ending = false; return; }
            if (lane.active) lane.died();
        }
    }
}

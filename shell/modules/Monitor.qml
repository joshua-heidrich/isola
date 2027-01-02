// =============================================================================
// Activity: the system monitor as a fullscreen modal, same stage as the
// Shortcuts sheet (ModalSheet: dark scrim, centered card that pops in).
//
// Concept: three columns. On the left the title and a rail of five
// "vitals" - CPU, Memory, GPU, Disk, Network - top to bottom, each with its
// live number and a 90s history sparkline (VitalTile). The selected vital
// is joined to the detail panel in the middle as one shape (TabPanel): the
// panel reaches out and takes the tile in, and the tab glides to the next
// vital on a click while the page crossfades. The panel spells the vital
// out (MonitorRails: big number, large chart, specifics). On the right the
// processes (ProcessTable), re-sorted after the selected vital's metric.
// Typing filters processes, ↑/↓ selects one, the End pill on the selected
// row sends SIGTERM (second click confirms).
//
// Data streams from sysmon.py, one JSON line per second, for the whole
// session: closed, it runs in its cheap "lite" mode (no process table)
// and only fills the histories, so the charts already show the last two
// minutes the moment the sheet opens. Opening switches it to "full".
// The three columns hang from one line: the rail's title, the panel's
// eyebrow and the process header all start at the panel's inset.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"
import "../liquid"
import "./monitor"
import "./quicksettings"
import "./monitor/Format.js" as Fmt

Scope {
    id: mon

    property bool shown: false
    signal dismissed()              // left by Esc or a click beside it: the owner closes it
    property string query: ""
    property string vital: "cpu"        // cpu | mem | gpu | disk | net
    property string sortKey: "cpu"      // a vital | name | pid
    property bool sortAsc: false
    property int selectedPid: -1
    property int armedPid: -1           // End pill clicked once
    readonly property int historyLen: 120    // samples = seconds

    // ---- Live sample ----
    property var host: ({ name: "", kernel: "", uptime: 0, load: [0, 0, 0] })
    property var cpu: ({ model: "", threads: 0, usage: 0, cores: [], freq: 0, temp: 0 })
    property var mem: ({ total: 1, used: 0, avail: 0, cached: 0, swapTotal: 0, swapUsed: 0 })
    property var gpu: null
    property var disks: []
    property var io: ({ read: 0, write: 0 })
    property var net: ({ iface: "", rx: 0, tx: 0, rxTotal: 0, txTotal: 0 })
    property var procs: []
    property bool haveSample: false

    // ---- Histories (newest last) ----
    property var cpuHist: []
    property var memHist: []
    property var memCacheHist: []   // used + cached
    property var gpuHist: []
    property var readHist: []
    property var writeHist: []
    property var rxHist: []
    property var txHist: []

    function toggle() { if (shown) close(); else open(); }
    function open() {
        query = "";
        selectedPid = -1;
        armedPid = -1;
        procs = [];
        shown = true;
        if (feed.running) feed.write("full\n");
    }
    function close() {
        shown = false;
        if (feed.running) feed.write("lite\n");
    }

    function push(arr, v) {
        const a = arr.slice(arr.length >= historyLen ? 1 : 0);
        a.push(v);
        return a;
    }

    // Always on; the mode follows the sheet (also after a restart)
    Process {
        id: feed
        running: true
        stdinEnabled: true
        command: ["python3", Theme.scripts + "/sysmon.py", "1", "lite"]
        onRunningChanged: {
            if (running && mon.shown) write("full\n");
            if (!running) respawn.start();
        }
        stdout: SplitParser {
            onRead: line => {
                let s;
                try { s = JSON.parse(line); } catch (e) { return; }
                mon.host = s.host; mon.cpu = s.cpu; mon.mem = s.mem; mon.gpu = s.gpu;
                mon.disks = s.disks; mon.io = s.io; mon.net = s.net;
                if (s.procs) mon.procs = s.procs;
                mon.haveSample = true;
                // The answer to "full" is off the beat: live values only
                if (s.extra) return;
                mon.cpuHist = mon.push(mon.cpuHist, s.cpu.usage);
                mon.memHist = mon.push(mon.memHist, 100 * s.mem.used / Math.max(1, s.mem.total));
                mon.memCacheHist = mon.push(mon.memCacheHist, 100 * Math.min(1, (s.mem.used + s.mem.cached) / Math.max(1, s.mem.total)));
                mon.gpuHist = mon.push(mon.gpuHist, s.gpu ? s.gpu.busy : 0);
                mon.readHist = mon.push(mon.readHist, s.io.read);
                mon.writeHist = mon.push(mon.writeHist, s.io.write);
                mon.rxHist = mon.push(mon.rxHist, s.net.rx);
                mon.txHist = mon.push(mon.txHist, s.net.tx);
            }
        }
    }
    Timer { id: respawn; interval: 5000; onTriggered: feed.running = true }

    // Sorted + filtered view of the process table, synced into a ListModel
    // in place (rows update, delegates stay - no flicker, scroll keeps)
    readonly property var visibleProcs: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w !== "");
        let rows = procs;
        if (words.length > 0)
            rows = rows.filter(p => {
                const hay = (p.name + " " + p.user + " " + p.pid).toLowerCase();
                return words.every(w => hay.indexOf(w) !== -1);
            });
        const k = sortKey, asc = sortAsc ? 1 : -1;
        rows = rows.slice().sort((a, b) => {
            if (k === "name") return asc * a.name.localeCompare(b.name);
            if (k === "pid") return asc * (a.pid - b.pid);
            const d = a[k] - b[k];
            return d !== 0 ? asc * d : b.cpu - a.cpu;
        });
        return rows;
    }
    onVisibleProcsChanged: procModel.sync()

    readonly property alias procModel: procModel
    ListModel {
        id: procModel
        function sync() {
            const rows = mon.visibleProcs;
            const n = Math.min(count, rows.length);
            for (let i = 0; i < n; i++) set(i, rows[i]);
            for (let i = count; i < rows.length; i++) append(rows[i]);
            while (count > rows.length) remove(count - 1);
        }
    }

    function selectVital(v) {
        vital = v;
        sortKey = v;                    // the table has a column for each
        sortAsc = false;
    }
    function sortBy(key) {
        if (sortKey === key) sortAsc = !sortAsc;
        else { sortKey = key; sortAsc = key === "name"; }
    }
    function moveSelection(delta) {
        const rows = visibleProcs;
        if (rows.length === 0) return;
        let i = rows.findIndex(p => p.pid === selectedPid);
        i = Math.max(0, Math.min(rows.length - 1, i + delta));
        selectedPid = rows[i].pid;
        armedPid = -1;
    }
    function endProcess(pid) {
        if (armedPid !== pid) { armedPid = pid; return; }
        Quickshell.execDetached(["kill", "-TERM", String(pid)]);
        armedPid = -1;
        selectedPid = -1;
    }

    Linger { id: linger; on: mon.shown }
    LazyLoader {
        active: linger.live && Looks.scene("monitor") === ""

        ModalSheet {
            id: win
            open: mon.shown
            sign: "activity"
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "activity"

            readonly property int pad: 44
            // The panel's inner margin; the other columns' headers align to it
            readonly property int inset: Theme.milk ? 34 : 40
            // Milk: one head over all three parts, which begin and end on one line
            readonly property int headH: Theme.milk ? 118 : 0
            readonly property int panelX: Theme.milk ? railW + 6 : railW
            // One distance between the rail's tiles, and from them to the panel
            readonly property int tileGap: 12
            readonly property int railW: Math.round(Math.max(300, Math.min(400, sheetWidth * 0.18)))
            readonly property int panelW: Math.round(Math.max(520, Math.min(740, sheetWidth * 0.33)))
            readonly property var vitals: ["cpu", "mem", "gpu", "disk", "net"]

            headroom: pad
            sheetWidth: Math.min(2260, roomX - 220)
            // Not the full height: denser rail tiles, a landscape chart
            sheetHeight: Math.min(roomY - 160, 1360)
            onDismissed: mon.dismissed()
            onFocusRequested: search.takeFocus()

            // The detail page follows the tab with a short crossfade
            // (no binding: the page would change before it has faded)
            property string shownVital: "cpu"
            Component.onCompleted: shownVital = mon.vital
            Connections {
                target: mon
                function onVitalChanged() { pageSwap.restart(); }
            }
            SequentialAnimation {
                id: pageSwap
                NumberAnimation { target: rails; property: "opacity"; to: 0; duration: 70; easing.type: Easing.InCubic }
                ScriptAction { script: win.shownVital = mon.vital }
                NumberAnimation { target: rails; property: "opacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: win.pad
                spacing: 34

                // ---- Rail + panel: one stage, the tab joins them ----
                Item {
                    id: stage
                    Layout.preferredWidth: win.railW + win.panelW
                    Layout.fillHeight: true

                    // The selected tile, in stage coordinates
                    readonly property Item selTile: tiles.children[Math.max(0, win.vitals.indexOf(mon.vital))] ?? null
                    // Glide only once the first layout has settled
                    property bool glide: false
                    Timer { interval: 400; running: true; onTriggered: stage.glide = true }

                    Plate {
                        visible: Theme.milk
                        glassRole: Plate.Plot
                        anchors { fill: parent; leftMargin: win.panelX; topMargin: win.headH }
                        radius: Theme.slab(26)
                        color: Theme.card
                    }
                    TabPanel {
                        visible: !Theme.milk
                        anchors.fill: parent
                        joinX: win.railW
                        filletR: tabR + win.tileGap
                        tabY: stage.selTile ? tiles.y + stage.selTile.y : 0
                        tabH: stage.selTile ? stage.selTile.height : 0
                        Behavior on tabY { enabled: stage.glide; Spring { kind: "snappy" } }
                        Behavior on tabH { enabled: stage.glide; Spring { kind: "snappy" } }
                    }

                    // Milk: the chosen vital lies on a pane like the one its page is on, and it glides
                    Plate {
                        visible: Theme.milk
                        // This tile carries a sparkline as well as a value.
                        glassRole: Plate.Plot
                        y: tiles.y + passage.rear
                        width: win.railW - win.tileGap
                        height: Math.max(0, passage.front - passage.rear)
                        radius: Theme.slab(26)
                        color: Theme.card
                    }
                    // ---- Rail: title, then the five vitals top to bottom ----
                    ColumnLayout {
                        width: win.railW
                        height: parent.height
                        spacing: Theme.milk ? 0 : 30

                        ColumnLayout {
                            Layout.leftMargin: Theme.milk ? 4 : 26
                            Layout.rightMargin: 36
                            Layout.topMargin: Theme.milk ? 0 : win.inset
                            Layout.preferredHeight: Theme.milk ? win.headH : -1
                            Layout.maximumHeight: Theme.milk ? win.headH : -1
                            Layout.alignment: Qt.AlignTop
                            spacing: 6
                            Eyebrow { visible: !Theme.milk; text: "SYSTEM"; accent: true }
                            Text {
                                text: "Activity"
                                color: Theme.headline
                                font { family: Theme.headFont; pixelSize: Theme.milk ? 44 : Theme.fontDisplay; bold: true }
                            }
                            DimText {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                text: mon.haveSample
                                    ? mon.host.name + " · up " + Fmt.uptime(mon.host.uptime)
                                    : "Sampling…"
                                font.pixelSize: Theme.islandFontSize - 3
                            }
                            Item { visible: Theme.milk; Layout.fillHeight: true }
                        }

                        ColumnLayout {
                            id: tiles
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            // Room for the panel's corner and the fillet below the last tab
                            Layout.bottomMargin: Theme.milk ? 0 : 70
                            spacing: win.tileGap
                            opacity: mon.haveSample ? 1 : 0.35
                            Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                            readonly property Item at: children[["cpu", "mem", "gpu", "disk", "net"].indexOf(mon.vital)] ?? null
                            Passage {
                                id: passage
                                begin: tiles.at?.y ?? 0
                                end: (tiles.at?.y ?? 0) + (tiles.at?.height ?? 0)
                                live: arrived.live
                            }
                            // (not while the sheet is laid out)
                            Timer { id: arrived; property bool live: false; interval: 400; running: true; onTriggered: live = true }

                            VitalTile {
                                gutter: win.tileGap
                                label: "CPU"
                                value: Fmt.pct(mon.cpu.usage)
                                alarm: (mon.cpu.usage - 70) / 30
                                detail: mon.cpu.temp > 0 ? Math.round(mon.cpu.temp) + " °C · " + mon.cpu.threads + " threads" : mon.cpu.threads + " threads"
                                hist: mon.cpuHist; minMax: 25; maxCap: 100; capacity: mon.historyLen
                                on: mon.vital === "cpu"
                                onClicked: mon.selectVital("cpu")
                            }
                            VitalTile {
                                gutter: win.tileGap
                                label: "MEMORY"
                                value: Fmt.bytes(mon.mem.used)
                                alarm: (100 * mon.mem.used / Math.max(1, mon.mem.total) - 70) / 30
                                detail: "of " + Fmt.bytes(mon.mem.total, 0) + " · " + Fmt.pct(100 * mon.mem.used / Math.max(1, mon.mem.total))
                                hist: mon.memHist; fixedMax: 100; capacity: mon.historyLen
                                on: mon.vital === "mem"
                                onClicked: mon.selectVital("mem")
                            }
                            VitalTile {
                                gutter: win.tileGap
                                label: "GPU"
                                value: mon.gpu ? Fmt.pct(mon.gpu.busy) : "—"
                                alarm: mon.gpu ? (mon.gpu.busy - 80) / 20 : 0
                                detail: mon.gpu ? Math.round(mon.gpu.temp) + " °C · " + Fmt.bytes(mon.gpu.vramUsed, 0) + " VRAM" : "No GPU telemetry"
                                hist: mon.gpuHist; minMax: 25; maxCap: 100; capacity: mon.historyLen
                                on: mon.vital === "gpu"
                                onClicked: mon.selectVital("gpu")
                            }
                            VitalTile {
                                gutter: win.tileGap
                                label: "DISK"
                                value: Fmt.rate(mon.io.read + mon.io.write)
                                detail: mon.disks.length > 0
                                    ? Fmt.bytes(mon.disks[0].used, 0) + " of " + Fmt.bytes(mon.disks[0].total, 0) + " on " + mon.disks[0].mount
                                    : ""
                                hist: mon.readHist; hist2: mon.writeHist; capacity: mon.historyLen
                                minMax: 262144; unitBase: 1024
                                on: mon.vital === "disk"
                                onClicked: mon.selectVital("disk")
                            }
                            VitalTile {
                                gutter: win.tileGap
                                label: "NETWORK"
                                value: "↓ " + Fmt.rate(mon.net.rx)
                                detail: "↑ " + Fmt.rate(mon.net.tx) + (mon.net.iface !== "" ? " · " + mon.net.iface : "")
                                hist: mon.rxHist; hist2: mon.txHist; capacity: mon.historyLen
                                minMax: 20480; unitBase: 1024
                                on: mon.vital === "net"
                                onClicked: mon.selectVital("net")
                            }
                        }
                    }

                    // ---- Panel: the selected vital, spelled out ----
                    MonitorRails {
                        id: rails
                        x: win.panelX + win.inset
                        y: win.headH + win.inset
                        width: parent.width - x - win.inset
                        height: parent.height - y - win.inset
                        vital: win.shownVital
                        host: mon.host
                        cpu: mon.cpu
                        mem: mon.mem
                        gpu: mon.gpu
                        disks: mon.disks
                        io: mon.io
                        net: mon.net
                        cpuHist: mon.cpuHist
                        memHist: mon.memHist
                        memCacheHist: mon.memCacheHist
                        gpuHist: mon.gpuHist
                        readHist: mon.readHist
                        writeHist: mon.writeHist
                        rxHist: mon.rxHist
                        txHist: mon.txHist
                        capacity: mon.historyLen
                    }
                }

                // ---- Processes: search on top, the table below ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 22

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.milk ? 0 : win.inset
                        Layout.preferredHeight: Theme.milk ? win.headH - parent.spacing - 12 : -1
                        Layout.leftMargin: 18
                        spacing: 24
                        ColumnLayout {
                            Layout.alignment: Qt.AlignTop
                            spacing: 6
                            Eyebrow { text: "PROCESSES" }
                            Text {
                                text: mon.query !== ""
                                    ? mon.visibleProcs.length + " of " + mon.procs.length
                                    : mon.procs.length + " running"
                                color: Theme.text
                                font { family: Theme.headFont; pixelSize: Theme.islandFontSize + 6; bold: true }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        SearchPill {
                            id: search
                            Layout.alignment: Theme.milk ? Qt.AlignTop : Qt.AlignVCenter
                            placeholder: "Search processes…"
                            onTextChanged: mon.query = text
                            onKeyPressed: ev => {
                                if (ev.key === Qt.Key_Escape) {
                                    if (mon.armedPid !== -1) mon.armedPid = -1;
                                    else if (mon.query !== "") search.clear();
                                    else mon.dismissed();
                                    ev.accepted = true;
                                } else if (ev.key === Qt.Key_Down) { mon.moveSelection(1); ev.accepted = true; }
                                else if (ev.key === Qt.Key_Up) { mon.moveSelection(-1); ev.accepted = true; }
                            }
                        }
                    }

                    ProcessTable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: procModel
                        sortKey: mon.sortKey
                        sortAsc: mon.sortAsc
                        selectedPid: mon.selectedPid
                        armedPid: mon.armedPid
                        totalCount: mon.procs.length
                        visibleCount: mon.visibleProcs.length
                        filtering: mon.query !== ""
                        onSortClicked: key => mon.sortBy(key)
                        onRowClicked: pid => {
                            mon.selectedPid = mon.selectedPid === pid ? -1 : pid;
                            mon.armedPid = -1;
                            search.takeFocus();
                        }
                        onEndClicked: pid => mon.endProcess(pid)
                    }
                }
            }
        }
    }
}

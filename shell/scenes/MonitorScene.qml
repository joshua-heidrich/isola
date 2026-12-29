// =============================================================================
// Activity scene: the sign that was clicked grows into its number, filled as far
// as the machine is busy. Its last two minutes run as one thread through the whole
// picture; under it the other four, and what is running, the busiest on top.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"
import "../liquid"
import "../modules/monitor/Format.js" as Fmt

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property real side: 0.075 * w
    readonly property string v: d.vital
    readonly property var keysOf: ["cpu", "mem", "gpu", "disk", "net"]
    readonly property var names: ({ cpu: "Processor", mem: "Memory", gpu: "Graphics", disk: "Disk", net: "Network" })
    readonly property real memPct: 100 * d.mem.used / Math.max(1, d.mem.total)
    function pct(k) { return k === "cpu" ? d.cpu.usage : k === "mem" ? memPct : k === "gpu" ? d.gpu?.busy ?? 0 : 0; }
    function said(k) { return k === "disk" ? Fmt.rate(d.io.read + d.io.write) : k === "net" ? Fmt.rate(d.net.rx + d.net.tx) : k === "gpu" && !d.gpu ? "none" : Math.round(pct(k)) + " %"; }
    readonly property bool flow: v === "disk" || v === "net"
    readonly property color tone: flow ? Theme.accent : Theme.level((pct(v) - 40) / 55)
    readonly property string figure: flow ? said(v).split(" ")[0] : Math.round(pct(v))
    readonly property string unit: flow ? said(v).split(" ")[1] : "%"

    // ---- The number ----
    Flight {
        id: hero
        x: s.side - 20; y: 150
        width: number.implicitWidth; height: 470
        Vessel {
            id: number
            y: -100
            text: s.figure; value: s.flow ? 0 : s.pct(s.v) / 100
            tone: s.tone
            font { pixelSize: 560; weight: Font.ExtraBold; letterSpacing: -36 }
        }
        Word { x: number.implicitWidth + 24; y: 356; text: s.unit; size: 84; dim: true }
    }

    // ---- What it is ----
    readonly property var facts: v === "cpu" ? [["Clock", (d.cpu.freq / 1000).toFixed(1) + " GHz"], ["Temperature", Math.round(d.cpu.temp) + "°"], ["Load", d.host.load.map(x => x.toFixed(1)).join("  ")], ["Running for", Fmt.uptime(d.host.uptime)]]
        : v === "mem" ? [["In use", Fmt.bytes(d.mem.used)], ["Cached", Fmt.bytes(d.mem.cached)], ["Of", Fmt.bytes(d.mem.total, 0)], ...(d.mem.swapTotal > 0 ? [["Swap", Fmt.bytes(d.mem.swapUsed)]] : [])]
        : v === "gpu" ? (d.gpu ? [["Memory", Fmt.bytes(d.gpu.vramUsed)], ["Temperature", Math.round(d.gpu.temp) + "°"], ["Power", Math.round(d.gpu.power) + " W"], ["Fan", Math.round(d.gpu.fan) + " rpm"]] : [["Nothing", "to read"]])
        : v === "disk" ? [["Read", Fmt.rate(d.io.read)], ["Write", Fmt.rate(d.io.write)], ...d.disks.slice(0, 3).map(x => [x.mount, Fmt.bytes(x.used, 0) + " of " + Fmt.bytes(x.total, 0)])]
        : [["Down", Fmt.rate(d.net.rx)], ["Up", Fmt.rate(d.net.tx)], ["Received", Fmt.bytes(d.net.rxTotal)], ["Sent", Fmt.bytes(d.net.txTotal)], ["Over", d.net.iface]]
    Column {
        x: 0.43 * s.w; y: 176
        spacing: 22
        Rise {
            width: 0.3 * s.w; height: 120
            Morph { text: s.names[s.v]; color: Theme.text; font { family: Theme.font; pixelSize: 88; weight: Font.ExtraBold; letterSpacing: -4 } }
        }
        Repeater {
            model: s.facts.length
            Rise {
                required property int index
                depth: 0.6; width: 0.3 * s.w; height: 48
                Word { text: s.facts[parent.index]?.[0] ?? ""; size: 38; dim: true }
                Word { x: 330; text: s.facts[parent.index]?.[1] ?? ""; size: 38 }
            }
        }
    }
    // Every core is a rod, as high as it is busy
    Rise {
        present: s.v === "cpu" && s.d.cpu.cores.length > 0
        x: s.w - s.side - width; y: 196; width: 0.2 * s.w; height: 400
        depth: 0.9
        Row {
            id: rods
            readonly property int n: s.d.cpu.cores.length
            readonly property real step: parent.width / Math.max(1, n)
            anchors.bottom: parent.bottom
            Repeater {
                model: rods.n
                Item {
                    id: rod
                    required property int index
                    readonly property real load: (s.d.cpu.cores[index] ?? 0) / 100
                    width: rods.step; height: 400
                    Rectangle {
                        anchors { bottom: parent.bottom; right: parent.right }
                        width: 0.56 * rods.step; radius: width / 2
                        height: Math.max(width, 400 * rod.load)
                        Behavior on height { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                        color: Theme.level((100 * rod.load - 40) / 55)
                    }
                }
            }
        }
    }
    // What is full, of memory, graphics memory and disks
    Column {
        x: s.w - s.side - width; y: 300
        width: 0.2 * s.w
        spacing: 60
        Repeater {
            model: s.v === "mem" ? [["in use", s.memPct / 100], ["cached", s.d.mem.cached / Math.max(1, s.d.mem.total)]] : s.v === "gpu" && s.d.gpu ? [["graphics memory", s.d.gpu.vramUsed / Math.max(1, s.d.gpu.vramTotal)]]
                : s.v === "disk" ? s.d.disks.slice(0, 3).map(x => [x.mount, x.used / Math.max(1, x.total)]) : []
            Rise {
                id: part
                required property var modelData
                width: 0.2 * s.w; height: 90
                Rectangle { id: got; y: 0; width: Math.max(26, part.width * part.modelData[1]); height: 26; radius: 13; color: Theme.level((100 * part.modelData[1] - 60) / 40) }
                Rectangle { x: got.width + 16; y: 10; width: Math.max(0, part.width - x); height: 6; radius: 3; color: Theme.trace(Theme.text, 0.25) }
                Word { y: 46; text: part.modelData[0] + "  " + Math.round(100 * part.modelData[1]) + " %"; size: 30; dim: true }
            }
        }
    }

    // ---- The last two minutes ----
    Item {
        id: strip
        x: 0; y: 700
        width: s.w; height: 250
        readonly property var hist: s.v === "cpu" ? s.d.cpuHist : s.v === "mem" ? s.d.memHist : s.v === "gpu" ? s.d.gpuHist
            : s.v === "disk" ? s.d.readHist.map((x, i) => x + (s.d.writeHist[i] ?? 0)) : s.d.rxHist.map((x, i) => x + (s.d.txHist[i] ?? 0))
        readonly property real most: hist.reduce((a, b) => Math.max(a, b), 0)
        property real top0: s.flow ? Math.max(262144, most * 1.1) : most > 50 ? 100 : most > 25 ? 50 : 25
        Behavior on top0 { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
        // three seconds are one point: a thread, no saw
        readonly property var pts: {
            const out = [];
            for (let i = hist.length; i > 0; i -= 3) { const part = hist.slice(Math.max(0, i - 3), i); out.unshift(part.reduce((a, b) => a + b, 0) / part.length); }
            return out;
        }
        readonly property string line: {
            const n = pts.length, step = width / 38;
            if (n < 2) return "M 0 200 L " + width + " 200";
            const p = pts.map((x, i) => ({ x: width + 40 - (n - 1 - i) * step, y: 220 - 200 * Math.min(1, x / top0) }));
            p.unshift({ x: Math.min(-40, p[0].x - step), y: p[0].y });
            let t = "M " + p[0].x + " " + p[0].y;
            for (let i = 0; i < p.length - 1; i++) {
                const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], e = p[Math.min(p.length - 1, i + 2)];
                t += " C " + (b.x + (c.x - a.x) / 6) + " " + (b.y + (c.y - a.y) / 6) + " " + (c.x - (e.x - b.x) / 6) + " " + (c.y - (e.y - b.y) / 6) + " " + c.x + " " + c.y;
            }
            return t;
        }
        property real spun: s.open ? 1 : 0
        Behavior on spun { NumberAnimation { duration: s.open ? 900 : 180; easing.type: Easing.OutCubic } }
        Item {
            width: strip.width * strip.spun; height: strip.height
            clip: true
            opacity: Math.min(1, 3 * strip.spun)
            Shape {
                width: strip.width; height: strip.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: s.tone; strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: strip.line } }
            }
        }
    }

    // ---- The five ----
    Column {
        x: s.side; y: 1040
        spacing: 6
        Repeater {
            model: s.keysOf
            Rise {
                id: one
                required property string modelData
                readonly property bool on: s.v === modelData
                width: 0.27 * s.w; height: 104
                Item {
                    id: oneBody
                    anchors.fill: parent
                    transformOrigin: Item.Left
                    Word { anchors.verticalCenter: parent.verticalCenter; text: s.names[one.modelData]; size: 60; dim: !one.on }
                    Word { anchors { verticalCenter: parent.verticalCenter; right: parent.right } text: s.said(one.modelData); size: 60; dim: !one.on }
                }
                Touch { of: oneBody; near: 1.03; room: 0; onClicked: s.d.selectVital(one.modelData) }
            }
        }
    }

    // ---- What runs ----
    Rise {
        x: 0.43 * s.w; y: 1030; width: s.w - s.side - x; height: 90
        Ask {
            id: ask
            anchors.fill: parent
            size: 60
            hint: "Processes"
            text: s.d.query
            onEdited: t => s.d.query = t
            onKeyed: ev => {
                if (ev.key === Qt.Key_Escape) { if (s.d.armedPid !== -1) s.d.armedPid = -1; else if (s.d.query !== "") { s.d.query = ""; ask.text = ""; } else s.d.close(); }
                else if (ev.key === Qt.Key_Down) s.d.moveSelection(1);
                else if (ev.key === Qt.Key_Up) s.d.moveSelection(-1);
                else if (ev.key === Qt.Key_Tab) s.d.selectVital(s.keysOf[(s.keysOf.indexOf(s.v) + 1) % 5]);
                else if (ev.key === Qt.Key_Delete && s.d.selectedPid !== -1) s.d.endProcess(s.d.selectedPid);
                else return;
                ev.accepted = true;
            }
        }
    }
    Rise {
        id: running
        x: 0.43 * s.w; y: 1130; width: s.w - s.side - x; height: s.h - y
        depth: 0.7
        ListView {
            id: list
            anchors.fill: parent
            model: s.d.procModel
            boundsBehavior: Flickable.DragOverBounds
            bottomMargin: 200
            delegate: Item {
                id: proc
                required property int pid
                required property string name
                required property real cpu
                required property real mem
                required property real gpu
                required property real disk
                required property real net
                readonly property bool chosen: s.d.selectedPid === pid
                readonly property bool armed: s.d.armedPid === pid
                readonly property string sort: ["cpu", "mem", "gpu", "disk", "net"].includes(s.d.sortKey) ? s.d.sortKey : "cpu"
                readonly property real much: proc[sort]
                readonly property real place: y - list.contentY + height / 2
                width: list.width; height: 62
                opacity: Math.max(0, Math.min(1, (place + 30) / 60, (list.height - place - 30) / 170))
                visible: opacity > 0.01
                Item {
                    id: procBody
                    anchors.fill: parent
                    transformOrigin: Item.Left
                    Word { id: procName; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - 620); text: proc.name; size: 40; dim: !proc.chosen && !(proc.much > 0) }
                    Word {
                        anchors { verticalCenter: parent.verticalCenter; right: parent.right }
                        text: proc.much < 0 ? "–" : proc.sort === "mem" ? Fmt.bytes(proc.much, 0) : proc.sort === "cpu" || proc.sort === "gpu" ? proc.much.toFixed(1) + " %" : Fmt.rate(proc.much)
                        size: 40; dim: !(proc.much > 0)
                    }
                }
                Touch { of: procBody; near: 1.02; room: 0; onClicked: { s.d.selectedPid = proc.chosen ? -1 : proc.pid; s.d.armedPid = -1; } }
                Item {
                    x: procName.width + 46; width: endWord.implicitWidth; height: parent.height
                    visible: proc.chosen
                    Word { id: endWord; anchors.verticalCenter: parent.verticalCenter; text: proc.armed ? "Really end it?" : "End"; size: 36; tone: Theme.danger }
                    Touch { of: endWord; room: 6; onClicked: s.d.endProcess(proc.pid) }
                }
            }
        }
    }
}

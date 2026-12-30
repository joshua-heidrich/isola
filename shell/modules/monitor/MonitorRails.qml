// Detail pages of the Activity sheet: the selected vital, spelled out on
// the panel next to the rail. Every page has the same build: the Hero
// (eyebrow, big live number, summary, then a large flowing chart that
// takes the spare height), the vital's own picture (cores by complex,
// memory and VRAM as composition bars, the volumes) and a strip of
// figures at the foot. Percent charts of bursty loads (CPU, GPU) scale to
// 25, 50 or 100 % so a quiet machine still draws a shape; memory stays
// on the full 100 %. A StackLayout keyed by `vital`; pure view, every
// sample and history arrives through properties.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."
import "Format.js" as Fmt

StackLayout {
    id: rails

    property string vital: "cpu"        // cpu | mem | gpu | disk | net
    property var host: ({ name: "", kernel: "", uptime: 0, load: [0, 0, 0] })
    property var cpu: ({ model: "", threads: 0, usage: 0, cores: [], layout: [], freq: 0, temp: 0 })
    property var mem: ({ total: 1, used: 0, avail: 0, cached: 0, swapTotal: 0, swapUsed: 0 })
    property var gpu: null
    property var disks: []
    property var io: ({ read: 0, write: 0 })
    property var net: ({ iface: "", rx: 0, tx: 0, rxTotal: 0, txTotal: 0 })
    property var cpuHist: []
    property var memHist: []
    property var memCacheHist: []        // used + cached, stacked under used
    property var gpuHist: []
    property var readHist: []
    property var writeHist: []
    property var rxHist: []
    property var txHist: []
    property int capacity: 120

    readonly property int gap: 40
    readonly property var rateFmt: v => v === 0 ? "0" : Fmt.rate(v)

    currentIndex: ["cpu", "mem", "gpu", "disk", "net"].indexOf(vital)

    // ---- CPU ----
    ColumnLayout {
        spacing: rails.gap
        Hero {
            capacity: rails.capacity
            eyebrow: rails.cpu.model.toUpperCase()
            value: Fmt.pct(rails.cpu.usage)
            alarm: (rails.cpu.usage - 70) / 30
            summary: "average over " + rails.cpu.threads + " threads"
            values: rails.cpuHist
            minMax: 25
            maxCap: 100
        }
        CoreBars {
            Layout.fillWidth: true
            usage: rails.cpu.cores
            layout: rails.cpu.layout ?? []
            barHeight: Theme.milk ? Math.min(190, Math.max(100, 0.24 * rails.height)) : 190
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 24
            Figure { label: "CLOCK"; value: rails.cpu.freq > 0 ? (rails.cpu.freq / 1000).toFixed(2) + " GHz" : "—" }
            Figure { label: "TEMPERATURE"; value: rails.cpu.temp > 0 ? Math.round(rails.cpu.temp) + " °C" : "—" }
            Figure { label: "LOAD 1 · 5 · 15"; value: rails.host.load.map(x => x.toFixed(2)).join("  ") }
        }
    }

    // ---- Memory ----
    ColumnLayout {
        spacing: rails.gap
        Hero {
            capacity: rails.capacity
            eyebrow: "MEMORY"
            value: Fmt.bytes(rails.mem.used)
            alarm: (100 * rails.mem.used / Math.max(1, rails.mem.total) - 70) / 30
            summary: "in use of " + Fmt.bytes(rails.mem.total, 0) + " · "
                + Fmt.pct(100 * rails.mem.used / Math.max(1, rails.mem.total))
            legend: ["Used", "Cached"]
            values: rails.memHist
            values2: rails.memCacheHist
            fixedMax: 100
        }
        Composition {
            Layout.fillWidth: true
            title: "COMPOSITION"
            caption: Fmt.bytes(rails.mem.total, 0) + " installed"
            total: rails.mem.total
            fmt: v => Fmt.bytes(v)
            // Cache is reclaimable and partly counted as available: clamp
            // so the three parts add up to the whole
            parts: {
                const t = rails.mem.total, u = Math.min(rails.mem.used, t);
                const c = Math.max(0, Math.min(rails.mem.cached, t - u));
                return [{ label: "Used", value: u, alpha: 1 },
                        { label: "Cached", value: c, alpha: 0.4 },
                        { label: "Free", value: Math.max(0, t - u - c), alpha: 0 }];
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 24
            Figure { label: "AVAILABLE"; value: Fmt.bytes(rails.mem.avail) }
            Figure { label: "SWAP"; value: rails.mem.swapTotal > 0 ? Fmt.bytes(rails.mem.swapUsed) + " of " + Fmt.bytes(rails.mem.swapTotal, 0) : "none" }
            Figure { label: "PRESSURE"; value: Fmt.pct(100 * rails.mem.used / Math.max(1, rails.mem.total)) }
        }
    }

    // ---- GPU ----
    ColumnLayout {
        spacing: rails.gap
        Hero {
            capacity: rails.capacity
            eyebrow: rails.gpu ? rails.gpu.name.toUpperCase() : "GPU"
            value: rails.gpu ? Fmt.pct(rails.gpu.busy) : "—"
            alarm: rails.gpu ? (rails.gpu.busy - 80) / 20 : 0
            summary: rails.gpu ? "busy" : "No GPU telemetry"
            values: rails.gpuHist
            minMax: 25
            maxCap: 100
        }
        Composition {
            Layout.fillWidth: true
            visible: rails.gpu !== null
            title: "VIDEO MEMORY"
            caption: rails.gpu ? Fmt.bytes(rails.gpu.vramTotal, 0) + " on board" : ""
            total: rails.gpu ? rails.gpu.vramTotal : 1
            fmt: v => Fmt.bytes(v)
            parts: rails.gpu
                ? [{ label: "Used", value: rails.gpu.vramUsed, alpha: 1 },
                   { label: "Free", value: Math.max(0, rails.gpu.vramTotal - rails.gpu.vramUsed), alpha: 0 }]
                : []
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 24
            Figure { label: "TEMPERATURE"; value: rails.gpu ? rails.gpu.temp.toFixed(0) + " °C" : "—" }
            Figure { label: "POWER"; value: rails.gpu ? rails.gpu.power.toFixed(0) + " W" : "—" }
            Figure { label: "FAN"; value: rails.gpu && rails.gpu.fan > 0 ? rails.gpu.fan + " rpm" : "idle" }
        }
    }

    // ---- Storage ----
    ColumnLayout {
        spacing: rails.gap
        Hero {
            capacity: rails.capacity
            eyebrow: "STORAGE"
            value: Fmt.rate(rails.io.read + rails.io.write)
            summary: "read " + Fmt.rate(rails.io.read) + " · write " + Fmt.rate(rails.io.write)
            legend: ["Read", "Write"]
            values: rails.readHist
            values2: rails.writeHist
            minMax: 262144
            unitBase: 1024
            fmt: rails.rateFmt
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 18
            Eyebrow { text: "VOLUMES" }
            Repeater {
                model: rails.disks
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Text {
                            text: modelData.mount
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontCaption + 1; bold: true }
                        }
                        DimText { text: modelData.dev + " · " + modelData.fs }
                        Item { Layout.fillWidth: true }
                        DimText { text: Fmt.bytes(modelData.used, 0) + " of " + Fmt.bytes(modelData.total, 0) }
                    }
                    Meter { Layout.fillWidth: true; frac: modelData.used / Math.max(1, modelData.total) }
                }
            }
        }
    }

    // ---- Network ----
    ColumnLayout {
        spacing: rails.gap
        Hero {
            capacity: rails.capacity
            eyebrow: rails.net.iface !== "" ? rails.net.iface.toUpperCase() : "NETWORK"
            value: "↓ " + Fmt.rate(rails.net.rx)
            summary: "↑ " + Fmt.rate(rails.net.tx) + " upload"
            legend: ["Download", "Upload"]
            values: rails.rxHist
            values2: rails.txHist
            minMax: 20480
            unitBase: 1024
            fmt: rails.rateFmt
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 24
            Figure { label: "RECEIVED"; value: Fmt.bytes(rails.net.rxTotal) }
            Figure { label: "SENT"; value: Fmt.bytes(rails.net.txTotal) }
            Figure { label: "INTERFACE"; value: rails.net.iface !== "" ? rails.net.iface : "—" }
        }
    }
}

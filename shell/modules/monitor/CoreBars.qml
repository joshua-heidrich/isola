// The CPU page's cores, laid out like the silicon: one slim level bar per
// thread, SMT siblings side by side as a core, cores clustered by the L3
// complex they share (sysmon.py's cpu.layout, e.g. 4 x 3 x 2 on a CPU
// with 12 cores). An idle thread rests as a dot at the foot of its track.
// Hovering a core spells it out in the caption and dims the others.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

ColumnLayout {
    id: bars

    property var usage: []          // percent per thread
    property var layout: []         // [[[0, 12], [1, 13], ...], ...]
    property real barHeight: 190

    readonly property var groups: layout.length > 0 ? layout : [usage.map((_, i) => [i])]
    readonly property int nCores: groups.reduce((n, g) => n + g.length, 0)
    readonly property int nThreads: groups.reduce((n, g) => n + g.reduce((m, c) => m + c.length, 0), 0)
    readonly property real groupGap: 30
    readonly property real coreGap: 12
    readonly property real threadGap: 4
    readonly property real barW: Math.max(4, Math.floor(
        (width - (groups.length - 1) * groupGap - (nCores - groups.length) * coreGap - (nThreads - nCores) * threadGap)
        / Math.max(1, nThreads)))

    // Core numbers count on across the complexes
    function coreBase(group) {
        let n = 0;
        for (let i = 0; i < group; i++) n += groups[i].length;
        return n;
    }
    property int hoverCore: -1
    property var hoverThreads: []

    spacing: 16

    RowLayout {
        Layout.fillWidth: true
        Eyebrow { text: "CORES" }
        Item { Layout.fillWidth: true }
        DimText {
            text: bars.hoverCore >= 0
                ? "Core " + bars.hoverCore + "  ·  " + bars.hoverThreads.map(t => Math.round(bars.usage[t] ?? 0) + "%").join("  ")
                : bars.nCores + " cores · " + bars.nThreads + " threads"
        }
    }

    Row {
        spacing: bars.groupGap

        Repeater {
            model: bars.groups

            Row {
                id: grp
                required property var modelData
                required property int index
                spacing: bars.coreGap

                Repeater {
                    model: grp.modelData

                    Row {
                        id: core
                        required property var modelData
                        required property int index
                        readonly property int number: bars.coreBase(grp.index) + index + 1
                        spacing: bars.threadGap
                        opacity: bars.hoverCore < 0 || bars.hoverCore === number ? 1 : 0.45
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered) {
                                    bars.hoverCore = core.number;
                                    bars.hoverThreads = core.modelData;
                                } else if (bars.hoverCore === core.number) {
                                    bars.hoverCore = -1;
                                }
                            }
                        }

                        Repeater {
                            model: core.modelData

                            Item {
                                id: thread
                                required property int modelData
                                readonly property real v: Math.max(0, Math.min(1, (bars.usage[modelData] ?? 0) / 100))
                                width: bars.barW
                                height: bars.barHeight

                                Rectangle {
                                    // Glass: a hair of ice for the bar to grow along
                                    anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                                    width: Theme.liquid ? 2 : parent.width
                                    radius: width / 2
                                    color: Theme.milk ? Theme.chip : Theme.trace(Theme.text, 0.07)
                                }
                                Rectangle {
                                    id: level
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                    height: parent.width + (parent.height - parent.width) * thread.v
                                    radius: width / 2
                                    color: Theme.milk ? Theme.fill : Theme.trace(Theme.accent, 0.55 + 0.45 * Math.sqrt(thread.v))
                                    // (milk: a whole sheet is drawn for every step, so trembling just jumps)
                                    Behavior on height {
                                        enabled: !Theme.milk || Theme.attended && Math.abs(targetValue - level.height) > 9
                                        NumberAnimation { duration: Theme.milk ? 220 : 700; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on color { enabled: !Theme.milk; ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

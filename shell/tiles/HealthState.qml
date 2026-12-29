// What the updates and the newest audit say, for every design made of tiles.
import QtQuick
import "../theme"
QtObject {
    required property var updater
    required property var auditor
    readonly property int pending: updater?.pending ?? 0
    readonly property int days: updater?.daysSince ?? -1
    // Yellow while fresh, orange after a week or with 200 updates, red after a month
    readonly property real urgency: Math.max(0.35 + 0.3 * Math.min(1, pending / 200),
        days < 7 ? 0.35 + 0.3 * Math.max(0, days) / 7 : 0.65 + 0.35 * (days - 7) / 23)
    readonly property var tally: mode === "running" ? updater.counted
        : (j => j?.kind === "build" && j.total > 0 ? [j.done, j.total] : null)(updater?.job)
    readonly property string mode: updater?.mode ?? "unknown"
    readonly property bool busy: updater?.working ?? false
    readonly property bool waiting: updater?.waiting ?? false
    readonly property bool pausable: updater?.pausable ?? false
    readonly property string activity: updater?.activity[1] ?? ""
    readonly property string count: tally ? tally[0] + "/" + tally[1] : ""
    readonly property int steps: (updater?.step ?? -1) >= 0 ? updater.steps.length : 0
    readonly property int step: Math.max(0, updater?.step ?? 0)
    readonly property real progress: updater?.fillProgress ?? 0
    readonly property bool filling: updater?.fillActive ?? false
    readonly property string label: mode === "restart" ? String(updater.gain?.updated || "")
        : mode === "available" || mode === "running" && pending > 0 ? String(updater.count) : ""
    // 0 all well .. 1 bad; -1 no state of its own
    readonly property real level: mode === "restart" || busy ? -1 : mode === "failed" ? 1 : mode === "paused" ? 0.6
        : mode === "current" ? 0 : mode === "available" ? urgency : -1
    // What a click does now: down (update) pause play turn (restart, again) or ""
    readonly property string action: mode === "running" ? (pausable ? "pause" : "") : mode === "restart" ? "turn"
        : busy ? "" : ({ available: "down", paused: "play", failed: "turn" })[mode] ?? ""

    readonly property var latest: auditor?.latest ?? null
    readonly property string score: latest ? String(latest.score) : "–"
    readonly property string next: latest && (updater?.nextScore ?? null) !== null && updater.nextScore !== latest.score ? String(updater.nextScore) : ""
    readonly property bool alarm: (latest?.cves?.exploited ?? 0) > 0
    readonly property color scoreColor: alarm ? Theme.level(1) : latest ? auditor.scoreColor(latest.score) : Theme.accent
}

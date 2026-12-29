// The state of the system: updates and the score of the newest audit. The
// parcel is the button for what is under way (update, pause, go on, restart);
// without an action it opens the System sheet, the shield its Security tab.
import QtQuick
import "../theme"
TileGroup {
    id: health
    required property var shell          // Bar.qml, takes the requests
    readonly property var up: shell.updater
    readonly property var latest: shell.auditor?.latest ?? null
    BoxTile {
        readonly property int pending: health.up?.pending ?? 0
        readonly property int days: health.up?.daysSince ?? -1
        // Yellow while fresh, orange after a week or with 200 updates, red after a month
        readonly property real urgency: Math.max(0.35 + 0.3 * Math.min(1, pending / 200),
            days < 7 ? 0.35 + 0.3 * Math.max(0, days) / 7 : 0.65 + 0.35 * (days - 7) / 23)
        readonly property var tally: mode === "running" ? health.up.counted
            : (j => j?.kind === "build" && j.total > 0 ? [j.done, j.total] : null)(health.up?.job)
        mode: health.up?.mode ?? "unknown"
        busy: health.up?.working ?? false
        waiting: health.up?.waiting ?? false
        pausable: health.up?.pausable ?? false
        activity: health.up?.activity[1] ?? ""
        count: tally ? tally[0] + "/" + tally[1] : ""
        steps: (health.up?.step ?? -1) >= 0 ? health.up.steps.length : 0
        step: Math.max(0, health.up?.step ?? 0)
        progress: health.up?.fillProgress ?? 0
        filling: health.up?.fillActive ?? false
        label: mode === "restart" ? String(health.up.gain?.updated || "")
            : mode === "available" || mode === "running" && pending > 0 ? String(health.up.count) : ""
        hue: mode === "restart" || busy ? Theme.accent
            : mode === "failed" ? Theme.level(1) : mode === "paused" ? Theme.level(0.6)
            : mode === "current" ? Theme.level(0) : mode === "available" ? Theme.level(urgency) : Theme.accent
        sat: mode === "unknown" ? 0.4 : 1
        onClicked: if (action !== "") health.up.act(); else health.shell.systemRequested()
    }
    ShieldTile {
        readonly property var after: health.up?.nextScore ?? null
        score: health.latest ? String(health.latest.score) : "–"
        next: health.latest && after !== null && after !== health.latest.score ? String(after) : ""
        alarm: (health.latest?.cves?.exploited ?? 0) > 0
        hue: alarm ? Theme.level(1) : health.latest ? health.shell.auditor.scoreColor(health.latest.score) : Theme.accent
        sat: health.latest ? 1 : 0.4
        onClicked: health.shell.securityRequested()
    }
}

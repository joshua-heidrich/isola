// =============================================================================
// Health pill: the state of the system, between the load and the system
// pill, without a word. Left the package: just green when the system is up
// to date, with the number of updates (a hammer for security fixes) that wait, a restart arrow once one is installed. Right the shield with the newest audit's
// score, and with the one to expect after the restart. Colored from green
// (all well) to red (Theme.level): the score as it is (red with a warning sign
// in the shield while a CVE is open that attackers are known to use), updates by how many
// there are and how long ago the last one was. While something runs - an
// update, a scan, or work started elsewhere (Jobs.qml) - an icon and a word
// in front say what it is at, and the pill fills in the accent
// (ProgressFill). The state stays visible next to it. A dot for every step of
// the whole process is there from its start until the restart; a paused one
// shows the pause sign, and the step it stopped at in orange.
// There is one button, for the process under way: pause, continue, restart at
// the end; without one it starts the updates that wait. Scanning alone and
// starting over are in the System sheet. A click beside the button opens that,
// on the score its Security tab.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

GroupPill {
    id: health

    property var auditor: null     // SecurityAudit scope
    property var updater: null     // SoftwareUpdate scope
    signal clicked()
    signal securityClicked()       // on the score

    backdrop: ProgressFill {
        id: work
        radius: health.radius
        active: health.updater?.fillActive ?? false
        moving: health.updater?.fillMoving ?? false
        progress: health.updater?.fillProgress ?? 0
        tone: health.updater?.fillTone ?? Theme.accent
    }

    WorkSeg {
        readonly property var latest: health.auditor?.latest ?? null
        readonly property bool exploited: (latest?.cves?.exploited ?? 0) > 0
        readonly property string mode: health.updater?.mode ?? "unknown"
        readonly property bool updating: mode === "running"
        readonly property int pending: health.updater?.pending ?? 0
        readonly property int days: health.updater?.daysSince ?? -1
        // Yellow while fresh, orange after a week or with 200 updates, red
        // after a month
        readonly property real urgency: Math.max(
            0.35 + 0.3 * Math.min(1, pending / 200),
            days < 7 ? 0.35 + 0.3 * Math.max(0, days) / 7 : 0.65 + 0.35 * (days - 7) / 23)
        busy: health.updater?.working ?? false
        building: !!health.updater?.fillMoving && (health.updater.phase === "fixing" || health.updater.job?.kind === "build")
        filled: work.visible
        waiting: health.updater?.waiting ?? false
        activityIcon: health.updater?.activity[0] ?? ""
        activity: health.updater?.activity[1] ?? ""
        // How many are done of how many: packages of an update, fix builds
        readonly property var tally: updating ? health.updater.counted
            : (j => j?.kind === "build" && j.total > 0 ? [j.done, j.total] : null)(health.updater?.job)
        // From the first step until the restart, also while it is paused
        steps: (health.updater?.step ?? -1) >= 0 ? health.updater.steps.length : 0
        step: Math.max(0, health.updater?.step ?? 0)
        stepColor: mode === "paused" ? fg : Theme.accent
        count: tally ? tally[0] + "/" + tally[1] : ""

        icon: ({ restart: "󰜉", failed: "󰀦", paused: "󰏤", available: pending > 0 ? "󰏗" : "󰣪" })[mode] ?? "󰏗"
        label: mode === "restart" ? health.updater.gain?.updated || ""
            : mode === "available" || updating && pending > 0 ? health.updater.count : ""
        fg: mode === "restart" ? Theme.accent
            : mode === "failed" ? Theme.level(1)
            : mode === "paused" ? Theme.level(0.6)
            : mode === "current" ? Theme.level(0)
            : mode === "available" || updating ? Theme.level(urgency)
            : Theme.textDim
        actionIcon: updating ? (health.updater.pausable ? "󰏤" : "")
            : mode === "restart" ? "󰜉"
            : busy ? ""        // a scan or a build of its own
            : ({ paused: "󰐊", available: "󰇚", failed: "󰑐" })[mode] ?? ""
        onActed: health.updater.act()

        tailIcon: exploited ? "󰻌" : "󰒃"
        tail: !latest ? "–"
            : (health.updater?.nextScore ?? latest.score) !== latest.score ? latest.score + " → " + health.updater.nextScore
            : latest.score
        tailFg: exploited ? Theme.level(1) : latest ? health.auditor.scoreColor(latest.score) : Theme.textDim

        onClicked: health.clicked()
        onTailClicked: health.securityClicked()
    }
}

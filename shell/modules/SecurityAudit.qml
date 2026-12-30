// =============================================================================
// Security audit, the data side: runs security-audit.py, keeps the newest
// audit, and knows how each vulnerable package gets fixed (routes, from
// security-fixes.py). It has no sheet of its own: security and updates share
// one, SoftwareUpdate.qml, with the findings in update/SecurityPanel.qml.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

Scope {
    id: audit

    // Scans, searches and builds started elsewhere
    Jobs {
        id: jobWatch
        onFinished: kind => { if (kind === "audit" && !audit.running) audit.refreshLatest(); else if (kind === "build") audit.loadRoutes(); }
    }
    readonly property var jobs: jobWatch.list.filter(j => j.kind !== "audit" || !audit.running)

    // The system pill's gear turns while an audit runs (also one started
    // in the background from quick settings or `qs ipc call audit start`)
    Binding {
        target: SystemState
        property: "auditBusy"
        value: audit.running || audit.jobs.length > 0
    }

    property bool running: false
    property int progress: 0
    property int progressTotal: 1
    property string progressCheck: ""
    readonly property real progressFrac: running ? progress / Math.max(1, progressTotal) : 0

    // Newest audit without its findings, for the health pill and the quick
    // settings: {score, grade, counts, cves, delta, epoch, current} | null
    property var latest: null
    property bool latestLoaded: false
    function refreshLatest() { summarizer.running = true; }
    onRunningChanged: if (!running) refreshLatest()
    Component.onCompleted: refreshLatest()
    Process {
        id: summarizer
        command: ["python3", Theme.scripts + "/security-audit.py", "summary"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    audit.latest = d.score !== undefined ? d : null;
                } catch (e) { audit.latest = null; }
                audit.latestLoaded = true;
                audit.loadRoutes();
            }
        }
    }

    // ---- How the vulnerable packages get fixed ----
    // [{package, version, route: next | build | built | none, to, fixed, left, ...}]
    property var routes: []
    readonly property alias searching: router.running
    function loadRoutes() { if (latest && !running) router.running = true; }
    function routeOf(item) {
        return routes.find(r => r.package === item.pname && r.version === item.version) ?? null;
    }
    // Names of the packages the next update builds with a fix
    readonly property var fixable: [...new Set(routes.filter(r => r.route === "build").map(r => r.package))]
    Process {
        id: router
        command: ["python3", Theme.scripts + "/security-fixes.py", "routes"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { audit.routes = JSON.parse(text); } catch (e) { console.warn("audit: no routes:", e); }
            }
        }
    }

    // ---- The findings, loaded with the sheet ----
    property var current: null
    function load() { lister.running = true; }
    Process {
        id: lister
        command: ["python3", Theme.scripts + "/security-audit.py", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { audit.current = JSON.parse(text)[0] ?? null; } catch (e) { audit.current = null; }
            }
        }
    }
    function run() {
        if (running) return;
        running = true;
        progress = 0;
        progressCheck = "Starting…";
        runner.running = true;
    }
    Process {
        id: runner
        command: ["python3", Theme.scripts + "/security-audit.py", "run"]
        stdout: SplitParser {
            onRead: line => {
                let d;
                try { d = JSON.parse(line); } catch (e) { return; }
                if (d.done) {
                    audit.running = false;
                    audit.current = d.done;
                } else {
                    audit.progress = d.progress;
                    audit.progressTotal = d.total;
                    audit.progressCheck = d.check;
                }
            }
        }
        onExited: audit.running = false
    }

    // Packages with CVEs still open, and the ones that were cleared or patched
    readonly property var cveItems: current && current.cves ? (current.cves.items || []) : []
    readonly property var openItems: cveItems.filter(i => i.cves.length > 0)
    readonly property var closedItems: cveItems.filter(i => i.cves.length === 0)
    // High severity, or known to be used by attackers whatever the score says.
    // Nobody scores the kernel's CVEs in time, so they count too.
    function exploited(item) { return (item.cves || []).some(c => c.exploited); }
    function severe(item) { return item.score >= 7 || exploited(item) || (item.kernel === true && item.cves.length > 0); }
    // What the scan cannot see is said on its own, not as passed or failed
    readonly property var coverage: current ? current.checks.filter(c => c.id === "coverage") : []
    function byStatus(list) { return current ? current.checks.filter(c => list.includes(c.status) && c.id !== "cve" && c.id !== "coverage") : []; }

    // The AI review's verdict on a CVE that is still open (cleared ones are
    // listed separately): only "affected" is said plainly, the rest was not
    // certain enough to clear it
    function aiLabel(ai) {
        if (!ai || ai.verdict === "affected") return "";
        return ai.verdict === "fixed" ? "AI: maybe fixed"
            : ai.verdict === "not_applicable" ? "AI: maybe n/a"
            : "AI: unclear";
    }
    // One line per package instead of a label on every CVE
    function aiSummary(item) {
        const judged = (item.cves || []).filter(c => c.ai);
        const cleared = (item.cleared || []).length;
        if (!judged.length && !cleared) return "";
        const confirmed = judged.filter(c => c.ai.verdict === "affected").length;
        const parts = [];
        if (confirmed) parts.push(confirmed + " confirmed");
        if (judged.length - confirmed) parts.push((judged.length - confirmed) + " uncertain");
        if (cleared) parts.push(cleared + " cleared");
        return "󰚩  " + parts.join("  ·  ");
    }

    // Green from 95, red below 40, like everything on the bar
    function scoreAlarm(score) { return (95 - score) / 55; }
    function scoreColor(score) { return Theme.level(scoreAlarm(score)); }
    function statusColor(s) {
        return s === "fail" ? Theme.danger : s === "warn" ? "#f0b35c" : s === "ok" ? Theme.accent : Theme.textDim;
    }
}

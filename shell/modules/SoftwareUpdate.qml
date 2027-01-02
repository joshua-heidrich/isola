// =============================================================================
// System: updates and security in one place. State and run of the update
// (system-update.py), and the fullscreen sheet for both (health pill, SYSTEM
// row in the quick settings).
//
// Concept: the ring on the left answers "is my system up to date?" - a check
// mark, the number of updates, or of security fixes that nixpkgs does not
// ship yet - and becomes the progress of a run, with the run's steps below
// it. Under the ring the security score. On the right the updates, what is
// vulnerable and how it gets fixed (SecurityPanel.qml), and every installed
// package with its version (PackageList.qml). While a run is on (or the log
// button is on) that side is the live log.
//
// One run does it all: look for updates, build the new system, scan it for
// CVEs, build the fixes nixpkgs lacks, ask for the password, install. It is
// the transient user unit `system-update` (password through polkit for the
// root half, see system-update.nix), so it carries on with the sheet closed
// or the shell restarted. The sheet asks for the password itself (auth,
// AuthPrompt.qml); only while another polkit agent serves the session it
// steps aside for that one's window and comes back afterwards.
//
// There is one process at a time. The health pill only acts on that one:
// pause, continue, restart at the end. Beginning again from the first step
// is a decision for this sheet ("Start over").
// =============================================================================
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../liquid"
import "../services"
import "./monitor"
import "./update"

Scope {
    id: upd

    property var auth: null         // AuthPrompt scope
    required property var auditor   // SecurityAudit scope

    signal restartRequested()       // installed: the owner confirms a reboot
    signal passwordPending()        // the polkit dialog is about to open
    signal returnRequested()        // password entered: show the sheet again

    // ---- State ----
    property var st: ({})           // system-update.py status
    property bool loaded: false
    // Set on click until the unit reports in (systemd-run takes a moment)
    property bool starting: false
    property real startAt: 0
    property bool pausing: false
    property real now: Date.now() / 1000

    readonly property string script: Theme.scripts + "/system-update.py"
    readonly property bool busy: starting || st.running === true
    readonly property string phase: busy ? (st.phase || "") : ""
    readonly property string mode: busy ? "running"
        : st.resume ? "paused"        // a newer run than the one that waits for a restart
        : st.restartPending ? "restart"
        : st.result === "failed" ? "failed"
        : st.available === true || st.available === false && fixes > 0 ? "available"
        : st.available === false ? "current"
        : "unknown"

    // ---- The whole process, always run from the first to the last step ----
    readonly property var steps: [
        { label: "Check for updates", phases: ["", "fetching"] },
        { label: "Download and build", phases: ["evaluating", "building"] },
        { label: "Check for vulnerabilities", phases: ["scanning"] },
        { label: "Build security fixes", phases: ["fixing"] },
        { label: "Password", phases: ["auth"] },
        { label: "Install", phases: ["installing", "flatpak", "finishing"] },
        { label: "Restart", phases: ["restart"] }
    ]
    // Where it is, or where it was interrupted; -1 when none is under way
    readonly property int step: {
        const at = mode === "running" ? phase : mode === "paused" ? st.resume : mode === "restart" ? "restart" : null;
        return at === null ? -1 : steps.findIndex(s => s.phases.includes(at));
    }
    readonly property string stepText: step < 0 ? "" : "Step " + (step + 1) + " of " + steps.length

    // Until the password is given nothing is installed, so it can stop
    readonly property bool askingHere: phase === "auth" && (auth?.active ?? false) && (auth?.forUpdate ?? false)
    readonly property bool pausable: mode === "running" && !starting && !pausing
        && (askingHere || ["fetching", "evaluating", "building", "scanning", "fixing"].includes(phase))
    readonly property bool canStartOver: mode === "paused" || mode === "restart" || mode === "failed"
        || pausable && !askingHere

    // ---- What the waiting restart brings (system-update.py preview) ----
    // {updated, fixed, packages: [{name, version, to, fixes}], before, after}
    readonly property var gain: mode === "restart" ? st.restart ?? null : null
    readonly property bool gainPending: mode === "restart" && previewProc.running
    readonly property var nextScore: gain ? gain.after : null
    // The system it was last worked out for, so a failure is not repeated
    property string previewed: ""
    function preview() {
        if (!st.restartPending || busy || previewProc.running) return;
        if (st.restart && st.restart.after !== null) return;
        const key = st.system + (st.finished || 0) + (st.restart ? st.restart.to : "");
        if (key === previewed) return;
        previewed = key;
        previewProc.running = true;
    }
    Process {
        id: previewProc
        command: ["python3", upd.script, "preview"]
        onExited: upd.refresh()
    }
    // The first half is there right away, the score may take a scan
    Timer { interval: 1500; running: previewProc.running; onTriggered: upd.refresh() }

    // Packages and apps an update would bring
    readonly property int pending: (st.packages || 0) + (st.apps || 0)
    // Vulnerable packages with a fix nixpkgs does not ship yet: the next run
    // builds them here
    readonly property int fixes: auditor.fixable.length
    // The number to show, and what it counts
    readonly property int count: pending > 0 ? pending : fixes
    readonly property string countLabel: (pending > 0 ? "UPDATE" : "FIX") + (count === 1 ? "" : pending > 0 ? "S" : "ES")
    // Age of the installed packages, and days since an update last ran
    readonly property real ageDays: st.revDate ? Math.max(0, (now - st.revDate) / 86400) : -1
    readonly property int daysSince: st.lastOk ? Math.max(0, Math.floor((now - st.lastOk) / 86400)) : -1
    readonly property color tone: mode === "running" || mode === "restart" ? Theme.accent
        : mode === "failed" ? Theme.danger
        : mode === "paused" ? Theme.level(0.6)
        : mode === "unknown" ? Theme.textDim
        : mode === "current" ? Theme.accent
        : daysSince < 7 ? Theme.accent
        : daysSince < 30 ? "#f0b35c" : Theme.danger

    // One number for the whole run: the phases before and after the build
    // are short, the build (downloads + builds) is most of the way
    readonly property real buildFrac: {
        const b = st.builds || [0, 0], s = st.subs || [0, 0];
        const total = b[1] + s[1];
        return total > 0 ? (b[0] + s[0]) / total : 0;
    }
    function fracAt(phase) {
        return ({ fetching: 0.03, evaluating: 0.06, auth: 0.90, installing: 0.93, flatpak: 0.96, finishing: 0.99 })[phase]
            ?? (phase === "building" ? 0.06 + 0.46 * buildFrac
              : phase === "scanning" ? 0.52 + 0.16 * stepFrac
              : phase === "fixing" ? 0.68 + 0.21 * stepFrac : 0.02);
    }
    readonly property real progress: busy ? fracAt(st.phase) : 0
    // [done, total] of the packages the phase of the moment works through:
    // builds and downloads together, or the security fixes; null = no count
    readonly property var counted: {
        const b = st.builds || [0, 0], s = st.subs || [0, 0];
        const c = !busy ? [0, 0] : st.phase === "building" ? [b[0] + s[0], b[1] + s[1]]
            : st.phase === "fixing" ? st.step || [0, 0] : [0, 0];
        return c[1] > 0 ? c : null;
    }
    readonly property real stepFrac: { const s = st.step || [0, 0]; return s[1] > 0 ? s[0] / s[1] : 0; }
    // The ring only ever moves forward during a run (a growing number of
    // expected downloads would otherwise pull it back); reset when idle
    property real progressShown: 0
    onProgressChanged: progressShown = busy ? Math.max(progressShown, progress) : 0
    readonly property real ring: mode === "running" ? progressShown
        : mode === "paused" ? fracAt(st.resume)
        : mode === "unknown" ? 0 : 1

    // ---- What is going on, for the health pill and the quick settings: a run,
    // an audit, or work started elsewhere (Jobs.qml) ----
    readonly property bool scanning: !busy && auditor.running
    readonly property var job: busy || scanning ? null
        : auditor.jobs.find(j => j.kind === "build") ?? auditor.jobs[0] ?? null
    readonly property bool working: busy || scanning || job !== null
    readonly property bool waiting: phase === "auth"
    // The fill of both (ProgressFill.qml); a paused run keeps it, at rest
    readonly property bool fillActive: working || mode === "paused"
    readonly property bool fillMoving: working && !waiting && !pausing
    readonly property color fillTone: working ? Theme.accent : tone
    readonly property real fillProgress: {
        if (busy) return progressShown;
        if (scanning) return auditor.progressFrac;
        if (job === null) return mode === "paused" ? ring : 0;
        const j = auditor.jobs.find(j => j.total > 0);
        return j ? j.done / j.total : -1;
    }
    // [icon, word]; a build names its package
    readonly property var activity: {
        const pkg = s => / \d/.test(s || "") ? s.split(" ")[0] : "Fixes";
        if (busy) return ({ scanning: ["󰍉", "Scan"], auth: ["󰌾", "Password"], fixing: ["󰣪", pkg(st.item)],
            installing: ["󰏔", "Install"], flatpak: ["󰏔", "Apps"], finishing: ["󰏔", "Install"] })[phase] ?? ["󰇚", "Update"];
        if (scanning) return ["󰍉", "Scan"];
        if (job === null) return ["", ""];
        return job.kind === "build" ? ["󰣪", pkg(job.item)] : ["󰍉", job.kind === "search" ? "Fixes" : "Scan"];
    }
    // The same in a title and one short line, for the quick settings
    readonly property string briefTitle: scanning ? "Security audit" : job ? job.title : title
    readonly property string brief: {
        if (scanning) return auditor.progressCheck;
        if (job) return [job.item, job.total > 0 ? job.done + " of " + job.total : ""].filter(s => s).join("  ·  ") || "Running";
        if (step < 0 || mode === "restart") return line;
        return stepText + "  ·  " + (waiting ? "Enter it to install"
            : counted ? counted[0] + " of " + counted[1] + (phase === "building" ? " packages" : " built")
            : steps[step].label);
    }

    function refresh() { statusProc.running = true; }

    // What an update would bring: every 3 hours, after a rebuild by hand, and
    // when somebody looks (at most hourly). Failed tries (offline) wait 10 min.
    readonly property alias checking: checkProc.running
    property real lastCheck: 0
    function check(maxAge) {
        const t = Date.now() / 1000;
        if (!loaded || busy || checking || SystemState.netKind === "none") return;
        if (!st.stale && t - (st.checked || 0) < maxAge) return;
        if (t - lastCheck < 600) return;
        lastCheck = t;
        checkProc.running = true;
    }
    Process {
        id: checkProc
        command: ["python3", upd.script, "check"]
        onExited: {
            upd.refresh();
            if (upd.shown) upd.loadPackages();
        }
    }
    function start(fresh) {
        if (busy && !(fresh && canStartOver)) return;
        const from = !fresh && mode === "paused" ? ring : 0;     // goes on where it stood
        starting = true;
        progressShown = from;
        startAt = Math.floor(Date.now() / 1000);
        startTimeout.restart();
        logLines.clear();
        logOpen = true;
        Quickshell.execDetached(["python3", script, "start", ...(fresh ? ["--fresh"] : [])]);
        Qt.callLater(refresh);
    }
    // From the first step, whatever is on or waits
    function startOver() { start(true); }
    function pause() {
        if (!pausable) return;
        if (askingHere) { auth.cancel(); return; }     // same as "not now"
        pausing = true;
        pauseProc.running = true;
    }
    Process {
        id: pauseProc
        command: ["python3", upd.script, "pause"]
        onExited: { upd.pausing = false; upd.refresh(); }
    }
    // The action of the moment: pause, continue, restart, update, try again
    function act() {
        if (mode === "running") pause();
        else if (mode === "restart") restartRequested();
        else start(false);
    }

    onBusyChanged: {
        if (busy) return;
        // Done: from the log back to the packages; a failure keeps the log
        if (mode !== "failed") logOpen = false;
        if (shown) loadPackages();
        // Nothing new: the process ends with a fresh audit right away,
        // otherwise after the restart (Maintenance.qml)
        if (st.result === "uptodate") auditor.run();
        else auditor.refreshLatest();     // and with it what is left to fix
    }

    // ---- A foreign password dialog is a normal window below any overlay ----
    readonly property bool foreignDialog: phase === "auth" && !(auth && auth.registered)
    property bool comeBack: false
    onPhaseChanged: {
        if (foreignDialog) {
            comeBack = shown;
            passwordPending();
        } else if (comeBack) {
            comeBack = false;
            if (busy) returnRequested();
        }
    }

    Component.onCompleted: refresh()
    Process {
        id: statusProc
        command: ["python3", upd.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let s;
                try { s = JSON.parse(text); } catch (e) { return; }
                // Starting: what is still reported belongs to the run before
                if (upd.starting) {
                    if (s.running && s.lastTry >= upd.startAt) upd.starting = false;
                    else s = Object.assign({}, s, { phase: "", resume: "", item: "", builds: [0, 0], subs: [0, 0], step: [0, 0] });
                }
                upd.st = s;
                upd.now = Date.now() / 1000;
                upd.loaded = true;
                upd.check(3 * 3600);
                upd.preview();
            }
        }
    }
    // Close-up while a run is on; otherwise only days go by (and a rebuild
    // by hand can leave a restart pending)
    Timer {
        interval: upd.busy ? 700 : 300000
        repeat: true
        running: true
        onTriggered: upd.refresh()
    }
    // A run that was started elsewhere
    Connections {
        target: SystemState
        function onUpdateBusyChanged() { upd.refresh(); }
    }
    Timer {
        id: startTimeout
        interval: 15000
        onTriggered: upd.starting = false   // systemd-run failed or the run ended at once
    }

    // ---- Texts ----
    function ago(epoch) {
        const d = now - epoch;
        if (d < 90) return "just now";
        if (d < 3600) return Math.round(d / 60) + " min ago";
        if (d < 86400) return Math.round(d / 3600) + " h ago";
        return Math.round(d / 86400) + " d ago";
    }
    function plural(n, word) { return n + " " + word + (n === 1 ? "" : "s"); }
    function summaryLine(s) {
        const parts = [];
        if (s.updated) parts.push(plural(s.updated, "package") + " updated");
        for (const h of (s.highlights || [])) parts.push(h);
        if (s.flatpaks) parts.push(plural(s.flatpaks, "app"));
        if (s.fixed) parts.push(s.fixed + (s.fixed === 1 ? "\u00a0vulnerability fixed" : "\u00a0vulnerabilities fixed"));
        return parts.join("  ·  ");
    }

    readonly property string gainLine: {
        if (!gain) return "";
        const parts = [gain.updated ? plural(gain.updated, "package") + " updated" : "Only settings change"];
        if (gain.fixed) parts.push(gain.fixed + (gain.fixed === 1 ? "\u00a0vulnerability fixed" : "\u00a0vulnerabilities fixed"));
        if (gain.after !== null) parts.push("security score " + (gain.after === gain.before ? "stays " + gain.after : gain.before + " → " + gain.after));
        return parts.join("  ·  ");
    }

    readonly property string title: ({
        running: pausing ? "Pausing…" : phase === "auth" ? "Waiting for password…" : "Updating…",
        restart: "Restart to finish",
        failed: "Update failed",
        paused: "Update paused",
        available: pending > 0 ? plural(pending, "update") + " available"
            : fixes + (fixes === 1 ? " security fix" : " security fixes") + " available",
        current: "Up to date",
        unknown: "System"
    })[mode]
    readonly property string line: (step >= 0 ? stepText + "  ·  " : "") + detail
    readonly property string detail: {
        if (mode === "paused") return steps[step].label + "  ·  everything before that is done, it goes on from there";
        if (mode === "running") {
            if (st.phase === "building") {
                const b = st.builds || [0, 0], s = st.subs || [0, 0], parts = [];
                if (s[1] > 0) parts.push(s[0] + " of " + s[1] + " downloaded");
                if (b[1] > 0) parts.push(b[0] + " of " + b[1] + " built");
                if (st.item) parts.push(st.item);
                return parts.length ? parts.join("  ·  ") : "Building the new system";
            }
            return ({
                fetching: "Checking nixos-unstable for updates",
                auth: "Enter your password to install",
                evaluating: "Preparing the new system",
                scanning: "Checking the new system for vulnerabilities",
                fixing: "Building security fixes  ·  " + (st.item || "Looking for fixes")
                    + (st.phase === "fixing" && counted ? "  ·  " + counted[0] + " of " + counted[1] + " built" : ""),
                installing: "Installing it as the next boot",
                flatpak: "Updating apps" + (st.item ? "  ·  " + st.item : ""),
                finishing: "Saving flake.lock to the repo"
            })[st.phase] ?? "Starting";
        }
        if (mode === "restart") return gainLine || summaryLine(st.summary || {}) || "A new system is installed";
        if (mode === "failed") return st.message || "See the log";
        if (checking) return "Checking for updates…";
        if (mode === "unknown") return "Not checked yet";
        const parts = [];
        if (mode === "available") {
            if (st.packages) parts.push(plural(st.packages, "package"));
            if (st.apps) parts.push(plural(st.apps, "app"));
            if (fixes) parts.push(fixes + (fixes === 1 ? " security fix" : " security fixes") + " built here");
            parts.push("checked " + ago(st.checked));
        } else {
            // Fresh from a run that found nothing (or only apps): say so
            const s = st.summary || {};
            if (st.result === "ok" && s.flatpaks && now - st.finished < 3600)
                parts.push(plural(s.flatpaks, "app") + " updated " + ago(st.finished));
            else if (st.checked) parts.push("Checked " + ago(st.checked));
        }
        return parts.join("  ·  ");
    }

    // ---- Sheet ----
    property bool shown: false
    signal dismissed()              // left by Esc or a click beside it: the owner closes it
    property bool logOpen: false
    property var packages: []        // system-update.py packages

    // Tab to open with; "" = the updates, or the programs without any
    property string tab: ""

    function toggle() { if (shown) close(); else open(); }
    // "security": straight to the vulnerabilities
    function toggleTab(name) {
        if (shown && (logOpen || tab !== name)) { tab = name; logOpen = false; }
        else if (shown) close();
        else { open(name); logOpen = false; }
    }
    function open(name) {
        if (foreignDialog) return;   // would cover it
        tab = name ?? "";
        logOpen = busy || mode === "failed";
        auditor.load();
        auditor.loadRoutes();
        refresh();
        check(3600);
        loadPackages();
        shown = true;
    }
    function close() { shown = false; }
    function loadPackages() { packagesProc.running = true; }

    Process {
        id: packagesProc
        command: ["python3", upd.script, "packages"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { upd.packages = JSON.parse(text); } catch (e) { console.warn("update: no package list:", e); }
            }
        }
    }

    // ---- Live log: user half and root half of the last run in one stream.
    // --merge: plain --follow only knows the current boot ----
    readonly property alias logLines: logLines
    ListModel { id: logLines }
    Process {
        running: upd.shown && upd.logOpen
        command: ["journalctl", "--follow", "--merge", "--lines=400", "--output=cat", "--since=@" + (upd.st.lastTry || 0),
            "_SYSTEMD_USER_UNIT=system-update.service", "+", "_SYSTEMD_UNIT=system-update.service"]
        onStarted: logLines.clear()
        stdout: SplitParser {
            onRead: data => {
                logLines.append({ line: data.replace(/\x1b\[[0-9;]*[A-Za-z]/g, "") });
                if (logLines.count > 600) logLines.remove(0, logLines.count - 600);
            }
        }
    }

    Linger { id: linger; on: upd.shown }
    LazyLoader {
        active: linger.live && Looks.scene("system") === ""

        ModalSheet {
            id: win
            open: upd.shown
            sign: "system"
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "software-update"

            readonly property int pad: 44
            readonly property int gap: 18
            readonly property color cardBg: Theme.veil(Theme.text, 0.05)
            readonly property color cardOn: Theme.veil(Theme.text, 0.11)

            headroom: pad
            sheetWidth: Math.min(2260, roomX - 220)
            onDismissed: upd.dismissed()
            onFocusRequested: {
                if (upd.auth?.embedded) rail.takeFocus();
                else if (!upd.logOpen) list.takeFocus();
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: win.pad
                spacing: 26

                // ---- Header: title left, log + action right ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Eyebrow { visible: !Theme.milk; text: "SYSTEM"; accent: true }
                        Text {
                            text: upd.title
                            color: Theme.headline
                            font { family: Theme.headFont; pixelSize: Theme.milk ? 44 : Theme.fontDisplay; bold: true }
                        }
                        DimText {
                            Layout.fillWidth: true
                            text: upd.line
                            color: upd.mode === "failed" ? Theme.danger : Theme.textDim
                            font.pixelSize: Theme.islandFontSize - 3
                        }
                    }

                    // From the first step again; while something would be
                    // cut off it asks once more
                    Plate {
                        id: overBtn
                        property bool armed: false
                        readonly property bool on: upd.canStartOver
                        onOnChanged: armed = false
                        Timer { running: overBtn.armed; interval: 3500; onTriggered: overBtn.armed = false }
                        implicitWidth: overLabel.implicitWidth + 44
                        implicitHeight: 56
                        radius: Theme.pill
                        visible: opacity > 0
                        opacity: on ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        Behavior on implicitWidth { Spring { kind: "snappy" } }
                        color: armed ? Theme.dangerFill : win.cardBg
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        scale: overArea.pressed ? 0.95 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow { onAccent: overBtn.armed }
                        Text {
                            id: overLabel
                            anchors.centerIn: parent
                            text: overBtn.armed ? "󰑓  From step 1?" : "󰑓  Start over"
                            color: overBtn.armed ? Theme.dangerFg : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animBase } }
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                        }
                        MouseArea {
                            id: overArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: overBtn.on
                            onClicked: {
                                if (!overBtn.armed && (upd.mode === "running" || upd.mode === "paused")) { overBtn.armed = true; return; }
                                overBtn.armed = false;
                                upd.startOver();
                            }
                        }
                    }
                    Plate {
                        implicitWidth: logLabel.implicitWidth + 44
                        implicitHeight: 56
                        radius: Theme.pill
                        color: upd.logOpen ? win.cardOn : win.cardBg
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        scale: logArea.pressed ? 0.95 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow {}
                        Text {
                            id: logLabel
                            anchors.centerIn: parent
                            text: "󰆍  Log"
                            color: upd.logOpen ? Theme.text : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animBase } }
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                        }
                        MouseArea { id: logArea; anchors.fill: parent; hoverEnabled: true; onClicked: upd.logOpen = !upd.logOpen }
                    }
                    Plate {
                        implicitWidth: actLabel.implicitWidth + 52
                        implicitHeight: 56
                        radius: Theme.pill
                        readonly property bool quiet: upd.busy
                        id: actBtn
                        opacity: !upd.busy || upd.pausable ? 1 : 0.5
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase } }
                        glassRole: Plate.Dense
                        color: quiet ? win.cardOn : Theme.fill
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        Behavior on implicitWidth { Spring { kind: "snappy" } }
                        scale: actArea.pressed ? 0.95 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow { active: actArea.enabled; onAccent: !actBtn.quiet }
                        Text {
                            id: actLabel
                            anchors.centerIn: parent
                            text: upd.pausing ? "󰏤  Pausing…"
                                : upd.busy ? "󰏤  Pause"
                                : upd.mode === "restart" ? "󰜉  Restart"
                                : upd.mode === "failed" ? "󰑐  Try again"
                                : upd.mode === "paused" ? "󰐊  Continue"
                                : upd.mode === "available" && upd.pending === 0 ? "󰣪  Fix now"
                                : "󰇚  Update now"
                            color: upd.busy ? Theme.text : Theme.accentFg
                            Behavior on color { ColorAnimation { duration: Theme.animBase } }
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                        }
                        MouseArea {
                            id: actArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !upd.busy || upd.pausable
                            onClicked: upd.act()
                        }
                    }
                }

                // ---- Work in the background, whoever started it ----
                Repeater {
                    model: upd.auditor.jobs
                    JobRow {
                        required property var modelData
                        Layout.fillWidth: true
                        job: modelData
                        color: win.cardBg
                    }
                }

                // ---- Body: rail + packages / log ----
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.milk ? 44 : win.gap + 4

                    UpdateRail {
                        id: rail
                        auth: upd.auth
                        auditor: upd.auditor
                        onSecurityRequested: { upd.tab = "security"; upd.logOpen = false; }
                        Layout.preferredWidth: Theme.milk ? 480 : 560
                        Layout.fillHeight: true
                        // (milk: it stands on the sheet, a card this tall would be mostly empty)
                        color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : win.cardBg
                        backend: upd
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        PackageList {
                            id: list
                            anchors.fill: parent
                            backend: upd
                            auditor: upd.auditor
                            overrun: Theme.milk ? win.below + win.pad : 0
                            cardBg: win.cardBg
                            onDismissed: upd.dismissed()
                            enabled: !upd.logOpen
                            opacity: upd.logOpen ? 0 : 1
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                        }

                        // Live log; follows the end until one scrolls up
                        Plate {
                            anchors.fill: parent
                            radius: Theme.slab(24)
                            glassRole: Plate.Plot
                            color: win.cardBg
                            opacity: upd.logOpen ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

                            // Not a ListView: it only estimates the height of
                            // wrapped lines and would stop short of the end
                            Flickable {
                                id: logView
                                property bool stick: true
                                readonly property real end: Math.max(0, contentHeight - height)
                                anchors.fill: parent
                                anchors.margins: 26
                                clip: true
                                contentWidth: width
                                contentHeight: logCol.height
                                boundsBehavior: Flickable.StopAtBounds
                                onEndChanged: if (stick) contentY = end
                                onMovementEnded: stick = contentY >= end - 4
                                Column {
                                    id: logCol
                                    width: logView.width
                                    Repeater {
                                        model: logLines
                                        delegate: Text {
                                            required property string line
                                            width: logCol.width
                                            text: line
                                            textFormat: Text.PlainText
                                            color: /error|failed/i.test(line) ? Theme.danger : Theme.textDim
                                            wrapMode: Text.WrapAnywhere
                                            font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
                                        }
                                    }
                                }
                            }
                            DimText {
                                anchors.centerIn: parent
                                visible: logLines.count === 0
                                text: upd.busy ? "Starting…" : "No log of an update"
                            }
                        }
                    }
                }
            }
        }
    }
}

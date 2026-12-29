// =============================================================================
// Weekly maintenance: when the PC starts or wakes up and the last software
// update is more than a week old, it runs right away, and with it the search
// for vulnerabilities and their fixes. An audit runs on its own when the
// system is another one than the last audit saw (the restart after an
// update), or when that is over a day old: what attackers use today was not on
// yesterday's list. A PC that never sleeps looks every hour whether it is time;
// only for the audit, the update keeps to starts and wake-ups. Nothing starts before the network
// is up and the session is unlocked: the update asks for the password, and
// behind the lock screen nobody would see the dialog. A dismissed or failed
// update is left alone for half a day instead of asking again on every wake;
// one that was cut off (shutdown, crash) goes on where it stopped. One that was
// paused by hand waits for the hand.
//
// Wake-up detection needs no logind listener: timers stand still during
// suspend, so the wall clock jumps between two ticks.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

Scope {
    id: maint

    required property var updater     // SoftwareUpdate scope
    required property var auditor     // SecurityAudit scope

    readonly property int maxAge: 7 * 86400
    readonly property int retryAfter: 12 * 3600
    readonly property int auditAge: 22 * 3600

    property bool pending: false      // a check is waiting for its moment
    property bool updateTried: false
    property bool auditTried: false

    // `auditOnly`: in the middle of the day, no password dialog out of nowhere
    function check(auditOnly) {
        updateTried = auditOnly === true;
        auditTried = false;
        pending = true;
        settle.restart();
    }
    function updateDue() {
        const now = Date.now() / 1000;
        if (updater.mode === "paused" && updater.st.result === "paused") return false;
        return now - updater.st.lastOk > maxAge && now - updater.st.lastTry > retryAfter;
    }
    function auditDue() {
        return !auditor.latest || !auditor.latest.current || Date.now() / 1000 - auditor.latest.epoch > auditAge;
    }
    function advance() {
        if (!pending || SystemState.netKind === "none") return;
        if (!updater.loaded || !auditor.latestLoaded) return;
        if (updater.busy || auditor.running) return;
        if (!updateTried && updater.mode === "paused" && updater.st.result === "interrupted") {
            updateTried = true;
            console.info("maintenance: going on with the interrupted update");
            updater.start(false);
        } else if (!updateTried && updateDue()) {
            updateTried = true;
            console.info("maintenance: the last update is over a week old, updating");
            updater.start(false);
        } else if (!auditTried && auditDue()) {
            auditTried = true;
            console.info("maintenance: new system or audit over a day old, auditing");
            auditor.run();
        } else {
            pending = false;
        }
    }

    Component.onCompleted: check()

    // Another system without a restart (nixos-rebuild switch): new score
    readonly property string system: updater.st.system ?? ""
    onSystemChanged: {
        if (system === "") return;
        auditor.refreshLatest();
        check();
    }

    // Start / wake-up: let the network and the desktop come up first
    Timer { id: settle; interval: 15000 }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        onTriggered: if (!maint.pending && maint.auditDue()) maint.check(true)
    }

    Timer {
        property real last: Date.now()
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            const now = Date.now(), slept = now - last > 30000;
            last = now;
            if (slept) maint.check();
            else if (maint.pending && !settle.running) lockCheck.running = true;
        }
    }

    // lock-screen.sh's handshake file, or its hyprlock fallback
    Process {
        id: lockCheck
        command: ["sh", "-c", "pidof hyprlock >/dev/null || grep -qx locked \"$XDG_RUNTIME_DIR/qs-lock.state\" 2>/dev/null"]
        onExited: code => { if (code !== 0) maint.advance(); }
    }
}

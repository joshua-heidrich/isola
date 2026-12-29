// =============================================================================
// State of the lock screen, shared by every screen's LockScreen: the typed
// password, the phase, whether the password pill is up, Caps Lock and the
// wallpaper. lock.qml feeds it from PAM; lock-preview.qml from fakes.
//
// Phases: idle (typing allowed) -> checking (PAM runs) -> idle again on a
// wrong password (failures bumps, the pill shakes) or unlocking (the exit
// animation runs, then lock.qml releases the lock).
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"

Scope {
    id: st

    property string password: ""
    property string phase: "idle"
    // Password pill up (any key or mouse move); hides again after a while
    // with nothing typed
    property bool revealed: false
    // The lock screen is in (false before it fades in and while it fades out)
    property bool shown: false
    // Bumps on every wrong password - the pill shakes on each
    property int failures: 0
    property bool capsLock: false
    property string wallpaper: ""

    signal submitted(string password)

    function reveal() {
        if (phase === "unlocking") return;
        revealed = true;
        hideTimer.restart();
    }
    function clear() {
        password = "";
        hideTimer.restart();
    }
    function submit() {
        if (phase !== "idle" || password.length === 0) return;
        phase = "checking";
        hideTimer.stop();
        submitted(password);
    }
    function fail() {
        phase = "idle";
        password = "";
        failures++;
        reveal();
    }
    function succeed() {
        phase = "unlocking";
        hideTimer.stop();
        shown = false;
    }

    // Nothing typed for a while: the pill steps back, the clock recenters
    Timer {
        id: hideTimer
        interval: 9000
        onTriggered: if (st.password.length === 0 && st.phase === "idle") st.revealed = false
    }

    FileView {
        path: Theme.stateDir + "/wallpaper"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: st.wallpaper = text().trim()
        onLoadFailed: {}
    }

    // Caps Lock from the keyboard LEDs (any keyboard), polled only while
    // the pill is up
    Timer {
        interval: 400
        running: st.revealed && st.shown
        repeat: true
        triggeredOnStart: true
        onTriggered: capsProc.running = true
    }
    Process {
        id: capsProc
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: st.capsLock = text.split(/\s+/).some(v => v !== "" && v !== "0")
        }
    }
}

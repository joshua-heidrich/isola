// =============================================================================
// Lock screen preview: the lock UI (modules/lock) in an ordinary overlay
// window, without locking anything - for working on the design, and
// screenshots work (a real lock blocks screencopy).
//   qs -p ~/.config/quickshell/lock-preview.qml
// Type and press Enter: "wrong" fails, anything else "unlocks" (closes).
// It closes itself after a minute in any case. IPC (qs -p <this> ipc call
// lockpreview <fn>): reveal | type <n> | check | fail | unlock | quit, and
// surface <glass|blur|solid|flat> | light <true|false> to try the looks
// (this instance only)
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "./theme"
import "./modules/lock"

ShellRoot {
    settings.watchFiles: false
    Component.onCompleted: Theme.plain = true     // no compositor behind it that cuts glass

    LockState {
        id: session
        property string tried: ""
        onSubmitted: password => {
            tried = password;
            fakePam.restart();
        }
    }

    // Stand-in for PAM: answers after a moment, like pam_unix
    Timer {
        id: fakePam
        interval: 1100
        onTriggered: session.tried === "wrong" ? session.fail() : preview.unlock()
    }

    QtObject {
        id: preview
        function unlock() {
            session.succeed();
            quitTimer.start();
        }
    }
    Timer { id: quitTimer; interval: 600; onTriggered: Qt.quit() }
    Timer { interval: 60000; running: true; onTriggered: Qt.quit() }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-lock-preview"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"
        LockScreen {
            anchors.fill: parent
            lockState: session
        }
    }

    IpcHandler {
        target: "lockpreview"
        function reveal(): void { session.reveal(); }
        function type(n: int): void { session.password = "x".repeat(n); session.reveal(); }
        function check(): void { session.phase = "checking"; }
        function fail(): void { session.fail(); }
        function unlock(): void { preview.unlock(); }
        function quit(): void { Qt.quit(); }
        function surface(mode: string): void { Theme.surfaceMode = mode; }
        function light(on: bool): void { Theme.lightPalette = on; }
    }
}

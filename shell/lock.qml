// =============================================================================
// Lock screen: ext-session-lock through Quickshell, as its own instance
// (lock-screen.sh starts it: qs -p ~/.config/quickshell/lock.qml). The look
// lives in modules/lock/ and follows the shell's Theme - lock-preview.qml
// shows it without locking.
//
// Its own process, with file watching off: editing or restarting the shell
// never touches an active lock. Passwords go through PAM, hyprlock's service
// (programs.hyprlock stays enabled as the fallback, lock-screen.sh).
//
// Handshake with lock-screen.sh in $XDG_RUNTIME_DIR/qs-lock.state: "locked"
// once the compositor holds the lock, "unlocked" once it is released. Ending
// any other way (crash, killed) makes the script hand the lock to hyprlock.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "./theme"
import "./modules/lock"

ShellRoot {
    id: root

    settings.watchFiles: false
    Component.onCompleted: Theme.plain = true     // no compositor behind it that cuts glass

    LockState {
        id: session
        onSubmitted: password => {
            pam.pending = password;
            pam.start();
        }
    }

    PamContext {
        id: pam
        property string pending: ""
        config: "hyprlock"
        onResponseRequiredChanged: {
            if (!responseRequired) return;
            respond(pending);
            pending = "";
        }
        onCompleted: result => {
            pending = "";
            if (result === PamResult.Success) root.unlock();
            else session.fail();
        }
        onError: error => {
            pending = "";
            console.warn("lock: PAM error", error);
            session.fail();
        }
    }

    FileView {
        id: handshake
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-lock.state"
        blockWrites: true
    }

    // Success: the exit animation runs (LockScreen, ~320 ms), then the
    // lock is released, then the process ends - after a moment, so the
    // release reaches the compositor before the connection closes
    function unlock() {
        session.succeed();
        releaseTimer.start();
    }
    Timer {
        id: releaseTimer
        interval: 340
        onTriggered: {
            lock.locked = false;
            handshake.setText("unlocked\n");
            quitTimer.start();
        }
    }
    Timer {
        id: quitTimer
        interval: 250
        onTriggered: Qt.quit()
    }

    WlSessionLock {
        id: lock
        locked: true
        onSecureChanged: if (secure) handshake.setText("locked\n")

        // Transparent surface: the crossfade shows the desktop underneath
        // (Hyprland misc.session_lock_xray); LockScreen's floor is opaque
        WlSessionLockSurface {
            color: "transparent"
            LockScreen {
                anchors.fill: parent
                lockState: session
            }
        }
    }
}

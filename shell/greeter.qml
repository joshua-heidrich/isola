// =============================================================================
// Login screen: the lock screen's look (modules/lock/) in front of greetd,
// with the session choice and the power actions along the bottom. greeter.nix
// runs it from the Nix store in a bare Hyprland, before anyone is logged in.
//
//   password  goes to greetd (PAM service "greetd"); a further question from
//             PAM (a code, an expired password) shows under the pill and the
//             pill takes the answer
//   success   the exit animation runs, greetd gets the session's command,
//             this process ends and greetd starts the session
//
// Handshake with the start script in $XDG_RUNTIME_DIR/greeter.state: "ready"
// once it is on screen, "launched" once greetd has the session. Anything else
// makes the script fall back to a text login.
//
// Preview in the running session, nothing is logged in ("wrong" fails):
//   qs -p ~/.config/quickshell/greeter.qml
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "./theme"
import "./modules/lock"
import "./modules/greeter"

ShellRoot {
    id: root

    settings.watchFiles: false
    Component.onCompleted: Theme.plain = true     // no compositor behind it that cuts glass

    readonly property bool preview: Quickshell.env("QS_GREETER") !== "1"

    LoginChoice { id: chosen }

    LockState {
        id: session
        onSubmitted: password => login.answer(password)
    }

    QtObject {
        id: login
        property string pending: ""
        property bool asked: false      // PAM waits for one more answer
        property string notice: ""      // what PAM says or asks, under the pill

        function answer(text) {
            notice = "";
            if (root.preview) {
                pending = text;
                fakePam.restart();
            } else if (asked) {
                asked = false;
                Greetd.respond(text);
            } else {
                pending = text;
                Greetd.createSession(chosen.user);
            }
        }
        function fail(why) {
            pending = "";
            asked = false;
            notice = why;
            session.fail();
        }
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                login.notice = message;
            } else if (login.pending !== "") {
                Greetd.respond(login.pending);
                login.pending = "";
            } else {
                login.asked = true;
                login.notice = message;
                session.password = "";
                session.phase = "idle";
                session.reveal();
            }
        }
        function onAuthFailure(message) { login.fail(""); }
        function onError(error) {
            console.warn("greeter: greetd error", error);
            // Also follows a refused password, which has had its shake
            if (session.phase === "checking") login.fail("Login failed, please try again");
        }
        function onReadyToLaunch() {
            session.succeed();
            leaveTimer.start();
        }
        function onLaunched() {
            chosen.remember();
            handshake.setText("launched\n");
            Qt.quit();
        }
    }

    // After the exit animation (LockScreen, 320 ms)
    Timer {
        id: leaveTimer
        interval: 340
        onTriggered: {
            if (root.preview) Qt.quit();
            else Greetd.launch([chosen.command], chosen.environment, false);
        }
    }

    // Preview only: stands in for PAM, answers after a moment
    Timer {
        id: fakePam
        interval: 1100
        onTriggered: {
            if (login.pending === "wrong") return login.fail("");
            session.succeed();
            leaveTimer.start();
        }
    }

    FileView {
        id: handshake
        path: root.preview ? "" : Quickshell.env("XDG_RUNTIME_DIR") + "/greeter.state"
        blockWrites: true
        printErrors: false
    }
    Timer {
        interval: 300
        running: !root.preview
        onTriggered: {
            if (!Greetd.available) {
                console.warn("greeter: greetd is not reachable");
                Qt.exit(1);
            } else {
                handshake.setText("ready\n");
            }
        }
    }

    // Nobody there: same times as the session's hypridle.conf
    function dpms(on) {
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.dpms({ action = "${on ? "enable" : "disable"}" })`]);
    }
    IdleMonitor {
        enabled: !root.preview
        timeout: 480
        onIsIdleChanged: root.dpms(!isIdle)
    }
    IdleMonitor {
        enabled: !root.preview
        timeout: 900
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-greeter"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            LockScreen {
                id: screenLook
                anchors.fill: parent
                lockState: session
                // The pill greets you right away, no key needed
                Component.onCompleted: session.reveal()
            }
            GreeterControls {
                anchors.fill: parent
                lockState: session
                choice: chosen
                notice: login.notice
                noticeY: screenLook.pillBottom + 22
                preview: root.preview
            }
        }
    }
}

// =============================================================================
// The session's polkit agent: password prompts of everything that needs root
// (software update, pkexec, GNOME settings, ...), drawn by the shell instead
// of a separate GTK window.
//
// An update asks right inside its sheet (UpdateRail) when that is open;
// every other request, and an update that was started in the background,
// gets a small sheet of its own. Both use AuthInput, the lock screen's
// password pill. Passwords only go to polkit (PAM runs in its own helper).
//
// Only one agent can serve a session. While another one holds the place
// (`registered` is false), it shows its own window and this stays quiet.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../../theme"
import ".."
import "../monitor"
import "../../liquid"
import "../../scenes"

Scope {
    id: auth

    required property var updater      // SoftwareUpdate scope
    signal promptOpened()              // the own sheet is about to open

    readonly property bool registered: agent.isRegistered
    property bool active: false
    property string message: ""
    property string actionId: ""
    // systemd names the unit in its message
    readonly property bool forUpdate: message.includes("system-update.service")
    property bool inSheet: false       // decided when the request comes in
    readonly property bool embedded: active && inSheet
    readonly property string title: !forUpdate ? "Password required"
        : updater.pending > 0 ? "Install " + updater.plural(updater.pending, "update") : "Install the update"

    // ---- State of the password pill (same names as LockState) ----
    property string password: ""
    property string phase: "idle"      // idle -> checking -> idle (wrong) | unlocking
    property bool revealed: true
    property int failures: 0
    property int wrong: 0              // failures of this request
    property bool capsLock: false

    // The request being answered, held here on purpose: the agent drops its own
    // `flow` as soon as a request is over, just before that flow says how it
    // ended, so whoever listens to agent.flow never hears it
    property var flow: null

    // PAM asks a moment after the request (or a failure) comes in: an Enter
    // before that waits for it
    property bool waiting: false
    function submit() {
        if (!active || phase !== "idle" || password === "") return;
        phase = "checking";
        waiting = true;
        flush();
    }
    function flush() {
        if (!waiting || !flow || !flow.isResponseRequired) return;
        waiting = false;
        flow.submit(password);
    }
    function cancel() {
        if (!active || phase === "unlocking") return;
        if (flow && !flow.isCompleted) flow.cancelAuthenticationRequest();
        end();
    }
    function end() {
        active = false;
        waiting = false;
        password = "";
    }

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: {
            leave.stop();
            auth.flow = flow;
            auth.password = "";
            auth.waiting = false;
            auth.phase = "idle";
            auth.wrong = 0;
            auth.message = flow.message;
            auth.actionId = flow.actionId;
            auth.inSheet = auth.forUpdate && auth.updater.shown;
            auth.active = true;
            if (!auth.embedded) auth.promptOpened();
        }
        onIsRegisteredChanged: console.info("auth: polkit agent", isRegistered ? "registered" : "not registered")
    }
    Connections {
        target: auth.flow
        function onIsResponseRequiredChanged() { auth.flush(); }
        function onAuthenticationSucceeded() {
            auth.password = "";
            auth.phase = "unlocking";
            leave.start();
        }
        function onAuthenticationFailed() {
            auth.password = "";
            auth.waiting = false;
            auth.phase = "idle";
            auth.wrong++;
            auth.failures++;
        }
        function onAuthenticationRequestCancelled() { auth.end(); }
    }
    Timer { id: leave; interval: 320; onTriggered: auth.end() }

    // Closing the Update sheet while it asks means "no"
    Connections {
        target: auth.updater
        function onShownChanged() {
            if (!auth.updater.shown && auth.embedded) auth.cancel();
        }
    }

    // Caps Lock from the keyboard LEDs, polled only while asking
    Timer {
        interval: 400
        running: auth.active
        repeat: true
        triggeredOnStart: true
        onTriggered: capsProc.running = true
    }
    Process {
        id: capsProc
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: auth.capsLock = text.split(/\s+/).some(v => v !== "" && v !== "0")
        }
    }

    // ---- Own sheet: in glass a scene, otherwise a window with a box ----
    Linger { id: linger; on: auth.active && !auth.inSheet }
    LazyLoader {
        active: linger.live && Theme.liquid
        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "glass-sheet"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            QtObject {
                id: place
                readonly property var owner: auth
                property bool started: false
                readonly property bool expanded: started && linger.on
                readonly property rect originRect: Qt.rect(win.width / 2 - 20, win.height / 2 - 20, 40, 40)
                function close() { scene.takeFocus(); }     // a stray click refuses nothing, Esc does (Beads)
            }
            Focus { amount: place.expanded ? 1 : 0; Behavior on amount { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
            AuthScene { id: scene; panel: place; Component.onCompleted: Qt.callLater(() => { place.started = true; takeFocus(); }) }
        }
    }
    LazyLoader {
        active: linger.live && !Theme.liquid

        ModalSheet {
            open: linger.on
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "auth-prompt"
            sheetWidth: 640
            sheetHeight: col.implicitHeight + 88
            // A stray click beside the sheet must not refuse the request;
            // Esc does (AuthInput)
            onDismissed: input.takeFocus()
            onFocusRequested: input.takeFocus()

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 44 }
                spacing: 0

                // Milk: the lock itself, a window to the wallpaper
                InkText {
                    visible: Theme.milk
                    Layout.alignment: Qt.AlignHCenter
                    text: auth.phase === "unlocking" ? "󰌿" : auth.forUpdate ? "󰏔" : "󰌾"
                    color: Theme.figure
                    font.pixelSize: 170
                }
                Plate {
                    visible: !Theme.milk
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 96
                    implicitHeight: 96
                    radius: 48
                    color: Theme.veil(Theme.accent, 0.16)
                    Text {
                        anchors.centerIn: parent
                        text: auth.phase === "unlocking" ? "󰌿" : auth.forUpdate ? "󰏔" : "󰌾"
                        color: Theme.accent
                        font { family: Theme.headFont; pixelSize: Theme.liquid ? 84 : 44 }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.milk ? 40 : 24
                    text: auth.title
                    color: Theme.headline
                    font { family: Theme.font; pixelSize: Theme.milk ? 42 : 30; bold: true }
                }
                DimText {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                    text: auth.forUpdate ? "The update runs in the background and becomes active with the next restart."
                        : auth.message
                }
                AuthInput {
                    id: input
                    Layout.fillWidth: true
                    Layout.topMargin: 30
                    prompt: auth
                }
                // What exactly asks, for everything but the known update
                DimText {
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    visible: !auth.forUpdate
                    horizontalAlignment: Text.AlignHCenter
                    text: auth.actionId
                    font.pixelSize: Theme.fontCaption - 3
                }
            }
        }
    }
}

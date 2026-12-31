// =============================================================================
// Speed test: how fast the internet line is, as a sheet like Activity and
// System (the worker script is adapted from Omarchy's, see NOTICE).
//
// Concept: one card per direction, side by side. Each carries the ring of
// the System sheet with the live number in it, and below it the same flowing
// line as the Activity charts: the whole run at a glance. Both cards share
// one scale, so they compare. The card being measured is lit, the other one
// waits; at the end both rings rest at the best second.
//
// 12 s per direction, one reading per second from network-speedtest.sh.
// Opening starts a run. Stop, Esc or a click beside the sheet end the
// traffic right away; Enter runs it again.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../liquid"
import "./monitor"
import "./speedtest"

Scope {
    id: st

    property bool shown: false
    signal dismissed()              // left by Esc or a click beside it: the owner closes it
    property string phase: ""        // "down" | "up" | "" = nothing runs
    property bool failed: false
    property bool stopped: false     // ended by hand, before both were measured
    property string finishedAt: ""
    property int left: 0             // seconds this direction still has
    readonly property bool running: phase !== ""
    readonly property int phaseSeconds: 12

    // Full scale of rings and lines: the next round stop above the best
    // reading, so the scale only ever grows during a run
    readonly property var scaleStops: [100, 250, 500, 1000, 2500, 5000, 10000]
    readonly property real fullScale: {
        const best = Math.max(down.peak, up.peak);
        return scaleStops.find(s => best <= s * 0.92) ?? scaleStops[scaleStops.length - 1];
    }

    function toggle() {
        if (shown) { close(); return; }
        shown = true;
        startRun();
    }
    function close() {
        stopRun();
        shown = false;
    }

    function startRun() {
        failed = false;
        stopped = false;
        down.reset();
        up.reset();
        enter("down");
    }
    function stopRun() {
        if (!running) return;
        stopped = true;
        enter("");
    }
    function enter(next) {
        clock.stop();
        down.stop();
        up.stop();
        phase = next;
        if (next === "") return;
        (next === "down" ? down : up).start();
        left = phaseSeconds;
        clock.start();
    }

    Timer {
        id: clock
        interval: 1000
        repeat: true
        onTriggered: {
            if (--st.left > 0) return;
            if (st.phase === "down") { st.enter("up"); return; }
            st.enter("");
            st.finishedAt = Qt.formatDateTime(new Date(), "HH:mm");
        }
    }

    // The worker died on its own: no network, or no test server
    function fail() {
        enter("");
        failed = true;
    }
    SpeedLane { id: down; direction: "down"; onDied: st.fail() }
    SpeedLane { id: up; direction: "up"; onDied: st.fail() }
    readonly property alias downLane: down
    readonly property alias upLane: up

    readonly property string title: phase === "down" ? "Measuring download…"
        : phase === "up" ? "Measuring upload…"
        : failed ? "Speed test failed"
        : stopped ? "Speed test stopped"
        : "Speed test"
    readonly property string line: running ? left + " s left"
        : failed ? "No answer from fast.com. Is the network up?"
        : stopped ? "Not measured to the end"
        : "Measured at " + finishedAt + "  ·  against fast.com"

    Linger { id: linger; on: st.shown }
    LazyLoader {
        active: linger.live && !Theme.liquid     // glass: scenes/SpeedScene.qml

        ModalSheet {
            id: win
            open: st.shown
            sign: "speed"
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "speed-test"

            readonly property int pad: 44
            readonly property color cardOn: Theme.veil(Theme.text, 0.11)

            headroom: pad
            sheetWidth: Math.min(1240, roomX - 220)
            sheetHeight: Math.min(750, roomY - 160)
            onDismissed: st.dismissed()
            onFocusRequested: keys.forceActiveFocus()

            Item {
                id: keys
                anchors.fill: parent
                anchors.margins: win.pad
                Keys.onReturnPressed: if (!st.running) st.startRun()
                Keys.onEnterPressed: if (!st.running) st.startRun()

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 26

                    // ---- Header: title left, the one action right ----
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Eyebrow { visible: !Theme.milk; text: "INTERNET"; accent: true }
                            Text {
                                Layout.fillWidth: true
                                text: st.title
                                color: Theme.headline
                                elide: Text.ElideRight
                                font { family: Theme.headFont; pixelSize: Theme.milk ? 44 : Theme.fontDisplay; bold: true }
                            }
                            DimText {
                                Layout.fillWidth: true
                                text: st.line
                                color: st.failed ? Theme.danger : Theme.textDim
                                font.pixelSize: Theme.islandFontSize - 3
                            }
                        }

                        Plate {
                            id: actBtn
                            implicitWidth: actLabel.implicitWidth + 52
                            implicitHeight: 56
                            radius: Theme.pill
                            color: st.running ? win.cardOn : Theme.fill
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            Behavior on implicitWidth { Spring { kind: "snappy" } }
                            scale: actArea.pressed ? 0.95 : 1
                            Behavior on scale { Spring { kind: "press" } }
                            HoverGlow { onAccent: !st.running }
                            Text {
                                id: actLabel
                                anchors.centerIn: parent
                                text: st.running ? "󰓛  Stop" : st.failed ? "󰑐  Try again" : "󰑐  Run again"
                                color: st.running ? Theme.text : Theme.accentFg
                                Behavior on color { ColorAnimation { duration: Theme.animBase } }
                                font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                            }
                            MouseArea {
                                id: actArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: st.running ? st.stopRun() : st.startRun()
                            }
                        }
                    }

                    // ---- The two directions ----
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 18

                        SpeedCard {
                            label: "󰇚  DOWNLOAD"
                            lane: down
                            live: st.phase === "down"
                            fullScale: st.fullScale
                            seconds: st.phaseSeconds
                        }
                        SpeedCard {
                            label: "󰕒  UPLOAD"
                            lane: up
                            live: st.phase === "up"
                            fullScale: st.fullScale
                            seconds: st.phaseSeconds
                        }
                    }
                }
            }
        }
    }
}

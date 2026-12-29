// =============================================================================
// System scene: is this machine up to date, and how safe is it? The sign from the
// bar becomes the answer: a check mark, how many updates wait, or how far a run
// is, filled up to there. Beside it what is going on and what can be done; below
// the steps or the facts, and everything there is to read (SystemLists.qml).
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property real side: 0.075 * w
    readonly property bool asking: d.auth?.embedded ?? false
    readonly property bool processing: d.busy || d.mode === "paused"
    readonly property var audit: d.auditor.latest
    onAskingChanged: if (asking) Qt.callLater(beads.takeFocus); else list.takeFocus()

    // ---- The answer ----
    Flight {
        id: hero
        x: s.side + 40; y: 150
        width: figure.implicitWidth; height: 400
        Vessel {
            id: figure
            readonly property bool sign: !s.d.busy && s.d.mode !== "available"
            y: -84
            text: s.asking ? "󰌾" : s.d.busy ? Math.round(100 * s.d.progressShown) : s.d.mode === "restart" ? "󰜉" : s.d.mode === "failed" ? "󰀦" : s.d.mode === "paused" ? "󰏤"
                : s.d.mode === "available" ? s.d.count : s.d.mode === "current" ? "󰄬" : "󰏗"
            value: s.d.busy ? s.d.progressShown : 1.3      // (signs reach beyond the digits)
            tone: s.d.tone
            font { pixelSize: 440; weight: Font.ExtraBold; letterSpacing: sign ? 0 : -28 }
        }
    }
    Rise {
        x: hero.x + hero.width + 90; y: 190; width: s.w - s.side - x; height: 300
        depth: 1.4
        Column {
            width: parent.width
            spacing: 20
            Morph { text: s.d.title; color: s.d.mode === "failed" ? Theme.danger : Theme.text; font { family: Theme.font; pixelSize: 112; weight: Font.ExtraBold; letterSpacing: -5 } }
            Word { width: parent.width; text: s.d.line.replace(/\s*·\s*/g, ", "); size: 38; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
            Row {
                topPadding: 18
                spacing: 84
                component Do: Item {
                    id: act
                    property string glyph
                    property string name
                    property color tone: Theme.text
                    property bool on: true
                    signal clicked()
                    width: actRow.width; height: 64
                    Row {
                        id: actRow
                        spacing: 20
                        Word { anchors.verticalCenter: parent.verticalCenter; text: act.glyph; size: 56; tone: act.tone; dim: !act.on }
                        Word { anchors.verticalCenter: parent.verticalCenter; text: act.name; size: 48; tone: act.tone; dim: !act.on }
                    }
                    Touch { of: actRow; onClicked: act.clicked() }
                }
                Do {
                    visible: !s.d.busy || s.d.pausable || s.d.pausing
                    glyph: s.d.busy ? "󰏤" : s.d.mode === "restart" ? "󰜉" : s.d.mode === "failed" ? "󰑐" : s.d.mode === "paused" ? "󰐊" : s.d.mode === "available" && s.d.pending === 0 ? "󰣪" : "󰇚"
                    name: s.d.pausing ? "Pausing" : s.d.busy ? "Pause" : s.d.mode === "restart" ? "Restart" : s.d.mode === "failed" ? "Try again" : s.d.mode === "paused" ? "Go on" : s.d.mode === "available" && s.d.pending === 0 ? "Fix now" : "Update now"
                    tone: s.d.busy ? Theme.text : Theme.accent
                    onClicked: s.d.act()
                }
                Do {
                    id: again
                    property bool armed: false
                    visible: s.d.canStartOver
                    Timer { running: again.armed; interval: 3500; onTriggered: again.armed = false }
                    glyph: "󰑓"; name: armed ? "From step 1?" : "Start over"; on: armed; tone: armed ? Theme.danger : Theme.text
                    onClicked: { if (!armed && (s.d.mode === "running" || s.d.mode === "paused")) { armed = true; return; } armed = false; s.d.startOver(); }
                }
                Do { glyph: "󰆍"; name: s.d.logOpen ? "Back" : "Log"; on: s.d.logOpen; onClicked: s.d.logOpen = !s.d.logOpen }
            }
        }
    }

    // ---- The password, when it is time for it ----
    Rise {
        present: s.asking
        x: s.side; y: 660; width: 0.27 * s.w; height: 200
        Beads { id: beads; width: parent.width; centered: false; prompt: s.d.auth; size: 40; enabled: s.asking }
    }

    // ---- Left: the way it goes, or how things are ----
    Column {
        x: s.side; y: s.asking ? 900 : 700
        Behavior on y { Spring { kind: "glide" } }
        spacing: 26
        Repeater {
            model: s.processing ? s.d.steps : []
            Rise {
                id: step
                required property var modelData
                required property int index
                readonly property bool done: index < s.d.step
                readonly property bool now: index === s.d.step
                width: 0.27 * s.w; height: 64
                Word { id: mark; width: 70; anchors.verticalCenter: parent.verticalCenter; text: step.done ? "󰄬" : step.index + 1; size: 46; dim: !step.now; tone: step.now ? s.d.tone : Theme.text }
                Word { x: 84; anchors.verticalCenter: parent.verticalCenter; text: step.modelData.label; size: step.now ? 48 : 40; dim: !step.now }
            }
        }
        Rise {
            present: !s.processing && s.audit !== null
            visible: present
            width: 0.27 * s.w; height: 200
            Item {
                id: scoreBody
                width: score.implicitWidth + 300; height: 180
                Vessel {
                    id: score
                    y: -40
                    text: s.d.nextScore ?? s.audit?.score ?? ""
                    value: (s.d.nextScore ?? s.audit?.score ?? 0) / 100
                    tone: s.audit ? s.d.auditor.scoreColor(s.d.nextScore ?? s.audit.score) : Theme.text
                    font { pixelSize: 200; weight: Font.ExtraBold; letterSpacing: -12 }
                }
                Word { x: score.implicitWidth + 34; y: 96; text: "Security"; size: 44; dim: true }
            }
            Touch { of: scoreBody; near: 1.03; onClicked: { s.d.tab = "security"; s.d.logOpen = false; } }
        }
        Repeater {
            model: s.processing ? [] : [
                ["Last update", s.d.st.lastOk ? s.d.ago(s.d.st.lastOk) : "never"],
                ["Next by itself", s.d.daysSince >= 0 && s.d.daysSince < 7 ? "in " + s.d.plural(7 - s.d.daysSince, "day") : "next start"],
                ["Last scan", s.d.auditor.running ? "now" : s.audit ? s.d.ago(s.audit.epoch) : "never"],
                ["Packages from", s.d.st.revDate ? Qt.formatDateTime(new Date(1000 * s.d.st.revDate), "d MMM") : "–"],
                ["Looked", s.d.checking ? "now" : s.d.st.checked ? s.d.ago(s.d.st.checked) : "never"]
            ]
            Rise {
                required property var modelData
                depth: 0.6; width: 0.27 * s.w; height: 46
                Word { text: parent.modelData[0]; size: 34; dim: true }
                Word { x: 330; text: parent.modelData[1]; size: 34 }
            }
        }
        // Work in the background, whoever started it
        Repeater {
            model: s.d.auditor.jobs
            Rise {
                id: job
                required property var modelData
                width: 0.27 * s.w; height: 110
                Word { width: parent.width; text: job.modelData.title; size: 36 }
                Word { y: 48; width: parent.width; text: [job.modelData.item, job.modelData.total > 0 ? job.modelData.done + " of " + job.modelData.total : ""].filter(x => x).join(", "); size: 28; dim: true }
                Rectangle { y: 96; visible: job.modelData.total > 0; height: 10; radius: 5; width: Math.max(10, parent.width * job.modelData.done / Math.max(1, job.modelData.total)); color: Theme.accent }
            }
        }
    }

    // ---- Right: packages, vulnerabilities, programs, the AI ----
    Rise {
        present: !s.d.logOpen
        x: 0.40 * s.w; y: 670; width: s.w - s.side - x; height: s.h - y - 30
        depth: 0.7
        SystemLists {
            id: list
            anchors.fill: parent
            backend: s.d
            onDismissed: s.d.close()
            enabled: !s.d.logOpen
            Component.onCompleted: Qt.callLater(() => { if (!s.asking) list.takeFocus(); })
        }
    }
    Rise {
        present: s.d.logOpen
        x: 0.40 * s.w; y: 690; width: s.w - s.side - x; height: s.h - y - 60
        depth: 0.7
        ListView {
            id: log
            anchors.fill: parent
            clip: true
            model: s.d.logLines
            property bool stick: true
            onCountChanged: if (stick) Qt.callLater(positionViewAtEnd)
            onMovementEnded: stick = atYEnd
            delegate: Word {
                required property string line
                width: log.width
                text: line; size: 26
                dim: !/error|failed/i.test(line)
                tone: /error|failed/i.test(line) ? Theme.danger : Theme.text
                wrapMode: Text.WrapAnywhere
                lineHeight: 1.12
            }
        }
        Word { visible: log.count === 0; text: s.d.busy ? "Starting" : "No log of an update"; size: 48; dim: true }
    }
}

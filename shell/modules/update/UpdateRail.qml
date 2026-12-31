// =============================================================================
// Left rail of the System sheet: the ring with a check mark or the number of
// updates (progress while a run is on), below it either the steps of the run,
// or the security score, when things last happened and when the next update
// runs by itself (Maintenance.qml).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../theme"
import ".."
import "../monitor"
import "../auth"

Plate {
    id: rail

    required property var backend      // SoftwareUpdate scope
    required property var auditor      // SecurityAudit scope
    property var auth: null            // AuthPrompt scope
    signal securityRequested()
    // The run waits for the password: asked for right below the ring
    readonly property bool asking: auth !== null && auth.embedded
    onAskingChanged: if (asking) takeFocus()
    function takeFocus() { input.takeFocus(); }

    radius: Theme.slab(24)

    // The steps have the place while a run is on, or waits to be continued
    readonly property bool processing: backend.busy || backend.mode === "paused"
    readonly property int nextIn: backend.daysSince < 0 ? 0 : 7 - backend.daysSince
    // Waiting for a restart: what it brings comes first
    readonly property var gain: backend.gain
    readonly property var gains: !gain ? [] : [
        { k: "Packages updated", v: gain.updated || "none" },
        { k: "Vulnerabilities fixed", v: gain.fixed || "none" },
        { k: "Security score", v: gain.after === null ? (backend.gainPending ? "checking…" : "–")
            : gain.after === gain.before ? "stays " + gain.after : gain.before + " → " + gain.after }
    ]
    readonly property var facts: [
        ...gains,
        { k: "Last update", v: backend.st.lastOk ? Qt.formatDateTime(new Date(backend.st.lastOk * 1000), "d MMM, HH:mm")
            + "  ·  " + backend.ago(backend.st.lastOk) : "never" },
        { k: "Next automatic", v: nextIn > 0 ? "in " + backend.plural(nextIn, "day") : "next start or wake" },
        { k: "Last scan", v: auditor.running ? "scanning…" : auditor.latest ? backend.ago(auditor.latest.epoch) : "never" },
        { k: "Packages from", v: backend.st.revDate ? Qt.formatDateTime(new Date(backend.st.revDate * 1000), "d MMM")
            + "  ·  " + backend.plural(Math.floor(backend.ageDays), "day") + " old" : "–" },
        { k: "Looked for updates", v: backend.checking ? "checking…" : backend.st.checked ? backend.ago(backend.st.checked) : "never" }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.milk ? 0 : 30
        spacing: 26

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            implicitWidth: 260
            implicitHeight: 260

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {   // track
                    strokeColor: Theme.trace(Theme.text, 0.10)
                    strokeWidth: 14
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 130; centerY: 130; radiusX: 116; radiusY: 116; startAngle: 135; sweepAngle: 270 }
                }
                ShapePath {   // value
                    strokeColor: rail.backend.ring > 0 ? rail.backend.tone : "transparent"
                    Behavior on strokeColor { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    strokeWidth: 14
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 130; centerY: 130; radiusX: 116; radiusY: 116
                        startAngle: 135
                        sweepAngle: 270 * Math.max(0.01, rail.backend.ring)
                        Behavior on sweepAngle { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    readonly property bool glyph: rail.backend.mode !== "available"
                    text: rail.asking ? (rail.auth.phase === "unlocking" ? "󰌿" : "󰌾")
                        : rail.backend.busy ? Math.round(100 * rail.backend.progressShown) + "%"
                        : rail.backend.mode === "restart" ? "󰜉"
                        : rail.backend.mode === "failed" ? "󰀦"
                        : rail.backend.mode === "paused" ? "󰏤"
                        : rail.backend.mode === "available" ? rail.backend.count
                        : rail.backend.mode === "current" ? "󰄬" : "󰏗"
                    color: rail.asking || glyph && !rail.backend.busy ? rail.backend.tone : Theme.text
                    font { family: Theme.headFont; pixelSize: rail.backend.busy && !rail.asking ? 56 : 72; bold: true }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: rail.asking ? "PASSWORD"
                        : rail.backend.busy ? rail.backend.stepText.toUpperCase()
                        : rail.backend.mode === "paused" ? "PAUSED"
                        : rail.backend.mode === "restart" ? "RESTART"
                        : rail.backend.mode === "failed" ? "FAILED"
                        : rail.backend.mode === "available" ? rail.backend.countLabel
                        : rail.backend.mode === "current" ? "UP TO DATE"
                        : rail.backend.checking ? "CHECKING" : "NOT CHECKED"
                    color: rail.backend.tone
                    Behavior on color { ColorAnimation { duration: 400 } }
                    font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true; letterSpacing: 3 }
                }
            }
        }

        // Password, unfolding between the ring and the steps
        Item {
            Layout.fillWidth: true
            Layout.topMargin: -10
            implicitHeight: rail.asking ? askCol.implicitHeight + 14 : 0
            Behavior on implicitHeight { Spring { kind: "sheet" } }
            opacity: rail.asking ? 1 : 0
            visible: opacity > 0 || rail.asking
            Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
            ColumnLayout {
                id: askCol
                width: parent.width
                spacing: 20
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: rail.auth?.title ?? ""
                    color: Theme.text
                    font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
                }
                AuthInput {
                    id: input
                    Layout.fillWidth: true
                    prompt: rail.auth
                }
            }
        }

        // Steps of the run and facts share the place and crossfade
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                spacing: 18
                opacity: rail.processing ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                Repeater {
                    model: rail.backend.steps
                    delegate: RowLayout {
                        id: stepRow
                        required property var modelData
                        required property int index
                        readonly property bool done: index < rail.backend.step
                        readonly property bool active: index === rail.backend.step
                        Layout.fillWidth: true
                        spacing: 18
                        Plate {
                            id: dot
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: Theme.corner(13)
                            color: Theme.milk && (stepRow.active || stepRow.done) ? (stepRow.active && rail.backend.mode === "paused" ? Theme.says(Theme.warm) : Theme.fill)    // (dyed: there is a sign on it)
                                : stepRow.active ? rail.backend.tone : stepRow.done ? Theme.accent
                                : Theme.trace(Theme.text, 0.10)
                            Behavior on color { ColorAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                            SequentialAnimation on opacity {
                                running: stepRow.active && rail.backend.busy
                                loops: Animation.Infinite
                                onStopped: dot.opacity = 1
                                NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutQuad }
                                NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad }
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: !Theme.liquid
                                text: stepRow.active ? "󰏤" : "󰄬"
                                color: Theme.accentFg
                                opacity: stepRow.done || stepRow.active && !rail.backend.busy ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.animSheet } }
                                font { family: Theme.font; pixelSize: 16; bold: true }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: stepRow.modelData.label
                            color: stepRow.active ? Theme.text : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: stepRow.active }
                        }
                    }
                }
            }

            ColumnLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                spacing: 16
                opacity: rail.processing ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                SecurityCard {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    auditor: rail.auditor
                    nextScore: rail.backend.nextScore
                    onOpened: rail.securityRequested()
                }
                Repeater {
                    model: rail.facts
                    delegate: RowLayout {
                        id: fact
                        required property var modelData
                        Layout.fillWidth: true
                        DimText { Layout.fillWidth: true; text: fact.modelData.k; font.pixelSize: Theme.fontBody - 2 }
                        Text {
                            text: fact.modelData.v
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontBody - 2; bold: true }
                        }
                    }
                }
                DimText {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                    text: "After a week the update runs by itself when the PC starts or wakes up, and asks for the password. It checks for vulnerabilities too, and builds the fixes nixpkgs does not have yet. Active with the next restart."
                    font.pixelSize: Theme.fontCaption - 2
                }
            }
        }
    }
}

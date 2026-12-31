// System row: whether the system is up to date, its security score, and the
// one button for the process under way. The ring holds a check mark or the
// number of updates. While something runs - an update, an audit, work started
// elsewhere - the whole card is the progress bar, like the health pill
// (ProgressFill.qml): the ring gives way to a disc with what it is at, the
// button pauses. A click on the rest of the row opens the System sheet, which
// also owns the state and the run (`upd`, SoftwareUpdate.qml).
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../theme"
import ".."

ColumnLayout {
    id: row

    property var upd: null         // SoftwareUpdate scope
    property var auditor: null     // SecurityAudit scope
    property bool scored: true     // with the security score
    property bool grouped: false   // a row of a CardGroup, which is its pane
    // The row fills up with a run. In a group it would be a block in the corner of the pane: there the ring says it
    readonly property bool filled: upd.fillActive && !grouped
    readonly property real ring: grouped && upd.fillActive ? upd.fillProgress : upd.ring
    readonly property var latest: auditor?.latest ?? null
    signal opened()                 // the owner closes the island and opens the sheet

    Layout.fillWidth: true
    spacing: 10

    Plate {
        Layout.fillWidth: true
        implicitHeight: row.grouped ? 82 : Theme.milk ? 76 : 80
        radius: Theme.slab(20)
        color: row.grouped ? Qt.rgba(0, 0, 0, 0) : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        scale: area.pressed ? 0.98 : 1
        Behavior on scale { Spring { kind: "press" } }
        ProgressFill {
            active: row.filled
            moving: row.upd.fillMoving
            progress: row.upd.fillProgress
            tone: row.upd.fillTone
        }
        HoverGlow { active: !row.grouped; reach: 190 }
        HoverField { visible: row.grouped; active: row.grouped && area.containsMouse; anchors.margins: 5; radius: Theme.slab(20) - 5 }

        // Below the action disc: the rest of the row opens the sheet
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: row.opened()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: row.grouped ? 10 : 14      // (in a group its ring stands above the sign of the next row)
            anchors.rightMargin: 16
            spacing: row.grouped ? 8 : 13

            // Status ring; a disc in the color of the fill while that is on
            Item {
                implicitWidth: 54
                implicitHeight: 54
                Rectangle {
                    anchors.centerIn: parent
                    width: 46
                    height: 46
                    radius: Theme.corner(23)
                    color: Theme.milk ? "transparent" : row.upd.fillTone
                    opacity: row.filled ? 1 : 0
                    scale: row.filled ? 1 : 0.8
                    Behavior on color { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                    Behavior on scale { Spring { kind: "smooth" } }
                }
                Shape {
                    anchors.fill: parent
                    opacity: row.filled ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.clearType ? Theme.trace(Theme.text, 0.12) : Theme.veil(Theme.text, 0.12)
                        strokeWidth: 5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 27; centerY: 27; radiusX: 22; radiusY: 22; startAngle: 135; sweepAngle: 270 }
                    }
                    ShapePath {
                        strokeColor: row.ring > 0 ? row.upd.tone : "transparent"
                        Behavior on strokeColor { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        strokeWidth: 5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 27; centerY: 27; radiusX: 22; radiusY: 22
                            startAngle: 135
                            sweepAngle: 270 * Math.max(0.01, row.ring)
                            Behavior on sweepAngle { enabled: Theme.glide; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                        }
                    }
                }
                // The number of updates; a glyph for every other state, pulsing
                // while the password is awaited
                Text {
                    id: ringText
                    anchors.centerIn: parent
                    readonly property bool glyph: row.filled || row.upd.mode !== "available"
                    text: row.upd.working ? row.upd.activity[0]
                        : row.upd.mode === "restart" ? "󰜉"
                        : row.upd.mode === "failed" ? "󰀦"
                        : row.upd.mode === "paused" ? "󰏤"
                        : row.upd.mode === "available" ? row.upd.count
                        : row.upd.mode === "current" ? "󰄬" : "󰏗"
                    color: row.filled ? Theme.accentFg : glyph ? row.upd.tone : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: glyph ? 20 : 16; bold: true }
                    SequentialAnimation on opacity {
                        running: row.upd.waiting && Theme.glide
                        loops: Animation.Infinite
                        onStopped: ringText.opacity = 1
                        NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: row.upd.briefTitle
                    color: Theme.text
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                }
                Text {
                    Layout.fillWidth: true
                    text: row.upd.brief
                    color: row.filled ? (Theme.clearType ? Theme.text : Theme.veil(Theme.text, 0.85))
                        : row.upd.mode === "failed" ? Theme.danger : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
                }
            }

            // Security score of the newest audit
            Text {
                visible: row.scored && row.latest !== null && !row.upd.working
                text: "󰒃 " + (row.latest?.score ?? "")
                color: row.latest ? row.auditor.scoreColor(row.latest.score) : Theme.textDim
                Behavior on color { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 1; bold: true }
            }

            // Action disc: accent when there is something to do, a quiet
            // track when the system is current (still runs a check + update)
            Plate {
                id: actBtn
                z: 2
                implicitWidth: 44
                implicitHeight: 44
                radius: Theme.pill
                readonly property bool quiet: row.upd.busy || row.upd.mode === "current"
                // From the password on a run can't be stopped any more
                opacity: actArea.enabled ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                color: quiet ? Theme.veil(Theme.text, 0.10) : Theme.fill
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                scale: actArea.pressed ? 0.9 : (actArea.containsMouse && !quiet ? 1.06 : 1)
                Behavior on scale { Spring { kind: "press" } }

                HoverGlow { active: actArea.enabled; onAccent: !actBtn.quiet; reach: 60 }

                Text {
                    anchors.centerIn: parent
                    text: row.upd.busy ? "󰏤" : row.upd.mode === "restart" ? "󰜉" : row.upd.mode === "failed" ? "󰑐" : row.upd.mode === "paused" ? "󰐊" : "󰇚"
                    color: actBtn.quiet ? Theme.text : Theme.accentFg
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: 20 }
                }
                MouseArea {
                    id: actArea
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    enabled: !row.upd.busy || row.upd.pausable
                    onClicked: row.upd.act()
                }
            }
        }
    }
}

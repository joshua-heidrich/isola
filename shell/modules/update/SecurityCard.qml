// Security part of the System sheet's rail: the newest audit's score with its
// change, what is open in one line, and a scan on its own (no password, no
// update). A click opens the Security tab.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."
import "../monitor"

Plate {
    id: card

    required property var auditor      // SecurityAudit scope
    property bool scannable: true      // not while an update runs, it scans itself
    readonly property var latest: auditor.latest
    readonly property color tone: latest ? auditor.scoreColor(latest.score) : Theme.textDim
    property var nextScore: null      // after the restart, when an update waits for one
    signal opened()

    readonly property string line: {
        if (auditor.running) return auditor.progressCheck;
        if (!latest) return "Not scanned yet";
        if (nextScore !== null) return (nextScore === latest.score ? "stays " : "→ ") + nextScore + " after the restart";
        const parts = [], c = latest.cves;
        if (c && c.exploited) parts.push(c.exploited + " actively exploited");
        if (c && c.critical) parts.push(c.critical + " critical");
        if (c && c.high) parts.push(c.high + " high");
        if (c && c.unrated) parts.push("kernel behind");
        if (c && !c.exploited && !c.critical && !c.high && !c.unrated) parts.push("no severe CVEs");
        const issues = latest.counts.fail - (latest.cveStatus === "fail" ? 1 : 0);
        if (issues) parts.push(issues + (issues === 1 ? " issue" : " issues"));
        // The CVE check itself is one of the warnings
        const warnings = latest.counts.warn - (latest.cveStatus === "warn" ? 1 : 0);
        if (warnings) parts.push(warnings + (warnings === 1 ? " warning" : " warnings"));
        return parts.join("  ·  ");
    }

    // Milk: part of the rail, without a box of its own
    readonly property int pad: Theme.milk ? 0 : 22
    implicitHeight: col.implicitHeight + (Theme.milk ? 16 : 40)
    radius: Theme.slab(20)
    color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : Theme.veil(Theme.text, 0.05)
    emblem: Theme.skin.glyphic ? "󰒃" : ""
    HoverCard { visible: !Theme.milk && opacity > 0 }
    HoverField { visible: Theme.milk; active: Theme.milk && leads.containsMouse; anchors { leftMargin: -14; rightMargin: -14 } radius: card.radius }

    MouseArea { id: leads; anchors.fill: parent; hoverEnabled: true; onClicked: card.opened() }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: card.pad }
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Text {
                text: card.latest ? card.latest.score : "–"
                color: card.latest ? Theme.reading(card.auditor.scoreAlarm(card.latest.score), card.tone, font.pixelSize) : card.tone
                Behavior on color { enabled: !Theme.milk; ColorAnimation { duration: 400 } }
                font { family: Theme.headFont; pixelSize: Theme.milk ? 56 : 44; weight: Theme.milk ? Font.ExtraBold : Font.Bold }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Eyebrow { Layout.fillWidth: true; text: "SECURITY" }
                RowLayout {
                    spacing: 10
                    Text {
                        text: card.auditor.running ? "Scanning…" : card.latest ? card.latest.grade : "No scan"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                    }
                    Text {
                        readonly property int delta: card.latest?.delta ?? 0
                        visible: !card.auditor.running && delta !== 0
                        text: (delta > 0 ? "▲ " : "▼ ") + Math.abs(delta)
                        color: delta > 0 ? Theme.level(0) : Theme.level(1)
                        font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
                    }
                }
            }
            Plate {
                glassRole: Plate.Reading
                visible: card.scannable
                implicitWidth: 44
                implicitHeight: 44
                radius: Theme.pill
                color: Theme.veil(Theme.text, 0.10)
                HoverGlow { active: !card.auditor.running; reach: 60 }
                scale: scanArea.pressed ? 0.9 : 1
                Behavior on scale { Spring { kind: "press" } }
                Text {
                    id: scanGlyph
                    anchors.centerIn: parent
                    text: "󰑐"
                    color: card.auditor.running ? Theme.accent : Theme.text
                    font { family: Theme.font; pixelSize: 20 }
                    RotationAnimation on rotation {
                        running: card.auditor.running
                        from: 0; to: 360
                        duration: 1200
                        loops: Animation.Infinite
                        onStopped: scanGlyph.rotation = 0
                    }
                }
                MouseArea {
                    id: scanArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !card.auditor.running
                    onClicked: card.auditor.run()
                }
            }
        }
        Meter {
            Layout.fillWidth: true
            frac: card.auditor.running ? card.auditor.progressFrac : card.latest ? card.latest.score / 100 : 0
            fill: card.auditor.running ? Theme.accent : card.tone
        }
        DimText {
            Layout.fillWidth: true
            text: card.line
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            font.pixelSize: Theme.fontCaption - 1
        }
    }
}

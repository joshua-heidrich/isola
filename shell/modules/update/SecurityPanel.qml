// =============================================================================
// Security side of the System sheet: the packages with open CVEs first, each
// with the way it gets fixed - by the next update, built here (or taken from
// the vendor) because a fix exists that nixpkgs does not ship yet, or not yet at all and why - then the
// audit's other findings. A click on a package opens its CVEs.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."
import "../monitor"

Item {
    id: panel

    required property var auditor      // SecurityAudit scope
    property color cardBg: "transparent"
    property real overrun: 0
    property bool showPassed: false
    property bool showClosed: false

    readonly property var routeInfo: ({
        next: { icon: "󰇚", label: "In the next update" },
        build: { icon: "󰣪", label: "Built here with the next update" },
        built: { icon: "󰄬", label: "Built here" },
        // A program that comes ready-made from its vendor
        buildVendor: { icon: "󰇚", label: "From the vendor with the next update" },
        builtVendor: { icon: "󰄬", label: "Ahead of nixpkgs, from the vendor" },
        has: { icon: "󰄬", label: "False alarm" },
        // The kernel, browsers on another project's engine: never built here
        wait: { icon: "󰔟", label: "Waits for its next release" },
        none: { icon: "󰔟", label: "No fix yet" }
    })

    ScrollPill {
        flickable: body
        anchors { top: body.top; bottom: body.bottom; left: body.right; leftMargin: (44 - width) / 2 - panel.out }
    }

    EdgeFade {
        flickable: body
        z: 1
        anchors { left: body.left; right: body.right; bottom: body.bottom }
    }
    // Milk: rows without a box reach out a little on both sides, for the pane under the pointer
    readonly property int out: Theme.milk ? 14 : 0
    Flickable {
        id: body
        anchors { fill: parent; leftMargin: -panel.out; rightMargin: -panel.out }
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight
        bottomMargin: panel.overrun
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id: col
            width: body.width
            spacing: 26

            // ---- A scan on its own (not as part of an update) ----
            Plate {
                Layout.fillWidth: true
                glassRole: Plate.Reading
                visible: panel.auditor.running
                implicitHeight: scanCol.implicitHeight + 40
                radius: Theme.slab(18)
                color: panel.cardBg
                ColumnLayout {
                    id: scanCol
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 24 }
                    spacing: 12
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: panel.auditor.progressCheck
                            color: Theme.text
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                        }
                        DimText { text: Math.round(100 * panel.auditor.progressFrac) + "%" }
                    }
                    Meter { Layout.fillWidth: true; frac: panel.auditor.progressFrac }
                }
            }

            DimText {
                visible: !panel.auditor.current && !panel.auditor.running
                Layout.topMargin: 6
                text: "Not scanned yet"
                font.pixelSize: Theme.fontBody
            }

            component SectionHead: RowLayout {
                id: head
                Layout.leftMargin: panel.out
                Layout.rightMargin: panel.out
                property string title: ""
                property int n: 0
                property bool folds: false
                property bool open: false
                signal toggled()
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                spacing: 10
                Eyebrow { text: head.title; accent: true }
                DimText { text: head.n; font.pixelSize: Theme.fontEyebrow }
                Item { Layout.fillWidth: true }
                GlyphButton {
                    visible: head.folds
                    text: head.open ? "󰅃" : "󰅀"
                    font.pixelSize: 18
                    onClicked: head.toggled()
                }
            }

            component Line: Text {
                Layout.fillWidth: true
                color: Theme.textDim
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
            }

            // ---- One package with CVEs ----
            component CveCard: Ruled {
                id: card
                required property var modelData
                required property int index
                property int count: 0
                last: index === count - 1
                textAt: cardCol.anchors.leftMargin + 74
                readonly property var route: panel.auditor.routeOf(modelData)
                readonly property bool exploited: panel.auditor.exploited(modelData)
                readonly property bool severe: panel.auditor.severe(modelData)
                readonly property var info: route ? panel.routeInfo[route.vendor && routeInfo[route.route + "Vendor"] ? route.route + "Vendor" : route.route] : null
                readonly property bool solved: route !== null && route.route !== "none" && route.route !== "wait"
                property bool open: false

                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + 32
                Behavior on implicitHeight { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                clip: true
                box: panel.cardBg
                HoverCard { visible: !Theme.milk && opacity > 0; reach: 260 }
                HoverHandler { id: hover }
                TapHandler { onTapped: card.open = !card.open }

                // "36 of 38 fixed", and why the rest is not
                readonly property string line: {
                    const n = modelData.cves.length, parts = [];
                    if (modelData.engine) parts.push("built on " + modelData.engine);
                    if (route && (route.route === "none" || route.route === "wait") && route.left.length) {
                        parts.push(n + (n === 1 ? " open CVE" : " open CVEs"), route.left[0].why);
                    } else if (route && route.route === "has") {
                        parts.push("this version already contains the fix");
                    } else if (route && modelData.kernel) {
                        parts.push(n + (n === 1 ? " open CVE" : " open CVEs"), route.to + " fixes all of them");
                    } else if (route) {
                        const left = route.left.reduce((sum, l) => sum + l.cves.length, 0);
                        const fixed = route.fixed.length;
                        parts.push(left ? fixed + " of " + (fixed + left) + " severe CVEs fixed"
                            : fixed === 1 ? "the severe CVE fixed" : "all " + fixed + " severe CVEs fixed");
                        if (route.ai.length) parts.push("󰚩  " + route.ai.length + " found by AI");
                        if (left) parts.push(route.left[0].why);
                    } else {
                        parts.push(n + (n === 1 ? " open CVE" : " open CVEs"));
                        if (!severe) parts.push("below high severity, waits for nixpkgs");
                        else if (panel.auditor.searching) parts.push("looking for a fix…");
                    }
                    return parts.join("  ·  ");
                }

                ColumnLayout {
                    id: cardCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.milk ? 14 : 20; topMargin: 16 }
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16
                        Plate {
                            implicitWidth: 58; implicitHeight: 34
                            radius: Theme.slab(10)
                            color: card.modelData.score >= 9 || card.exploited ? Theme.dangerFill
                                : card.severe ? Theme.milk ? Theme.says(Qt.color("#f0b35c")) : "#f0b35c"
                                : Theme.veil(Theme.text, 0.10)
                            Text {
                                anchors.centerIn: parent
                                text: card.modelData.score > 0 ? card.modelData.score.toFixed(1) : "—"
                                color: card.severe ? Theme.dangerFg : Theme.textDim
                                font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                spacing: 12
                                Text {
                                    text: card.modelData.pname
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                                }
                                DimText { text: card.modelData.version }
                                Text {
                                    visible: card.exploited
                                    text: "󰀦  used in attacks"
                                    color: Theme.danger
                                    font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                                }
                                Text {
                                    visible: card.solved && card.route.to !== ""
                                    text: "→ " + (card.route?.to ?? "")
                                    color: Theme.accent
                                    font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                                }
                            }
                            DimText {
                                Layout.fillWidth: true
                                text: card.line
                                font.pixelSize: Theme.fontCaption - 1
                            }
                        }
                        // How it gets fixed
                        Plate {
                            visible: card.info !== null
                            implicitWidth: badge.implicitWidth + 32
                            implicitHeight: 40
                            radius: Theme.pill
                            color: card.solved ? Theme.veil(Theme.accent, 0.16)
                                : Theme.veil(Theme.text, 0.08)
                            Text {
                                id: badge
                                anchors.centerIn: parent
                                text: card.info ? card.info.icon + "  " + card.info.label : ""
                                color: card.solved ? Theme.accent : Theme.textDim
                                font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
                            }
                        }
                        Text {
                            text: card.open ? "󰅃" : "󰅀"
                            color: Theme.textDim
                            opacity: hover.hovered || card.open ? 1 : 0.35
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                            font { family: Theme.font; pixelSize: 16 }
                        }
                    }

                    // Opened: where the fix comes from, what stays open, every CVE
                    Loader {
                        Layout.fillWidth: true
                        active: card.open
                        visible: active
                        sourceComponent: ColumnLayout {
                            spacing: 6
                            Repeater {
                                model: card.route ? card.route.origin : []
                                delegate: Line { required property string modelData; text: "󰣪  " + modelData; color: Theme.accent }
                            }
                            Repeater {
                                model: card.route ? card.route.left : []
                                delegate: Line {
                                    required property var modelData
                                    text: "󰔟  " + modelData.cves.join(", ") + "  ·  " + modelData.why
                                    color: Theme.text
                                }
                            }
                            Line {
                                visible: text !== ""
                                Layout.topMargin: 6
                                text: panel.auditor.aiSummary(card.modelData)
                            }
                            Repeater {
                                // The most pressing first; the kernel brings hundreds
                                model: card.modelData.cves.slice(0, 60)
                                delegate: Line {
                                    required property var modelData
                                    readonly property string label: panel.auditor.aiLabel(modelData.ai)
                                    color: modelData.exploited ? Theme.danger : Theme.textDim
                                    text: modelData.id + "  " + (modelData.score > 0 ? modelData.score.toFixed(1) + "  " : "")
                                        + (modelData.exploited ? "used in attacks, listed " + modelData.exploited + "  ·  " : "")
                                        + (modelData.epss >= 0.01 ? Math.round(100 * modelData.epss) + "% likely to be exploited  ·  " : "")
                                        + (label ? label + "  ·  " : "") + modelData.description
                                        + (modelData.ai ? "\n󰚩  " + modelData.ai.reason : "")
                                }
                            }
                            Line {
                                visible: card.modelData.cves.length > 60
                                text: "and " + (card.modelData.cves.length - 60) + " more"
                            }
                            Repeater {
                                model: card.modelData.patched || []
                                delegate: Line {
                                    required property var modelData
                                    text: "󰄬  " + modelData.id + "  "
                                        + (modelData.patch.startsWith("built here") ? modelData.patch : "patched in nixpkgs (" + modelData.patch + ")")
                                    color: Theme.accent
                                }
                            }
                            Repeater {
                                model: card.modelData.cleared || []
                                delegate: Line {
                                    required property var modelData
                                    text: "󰚩  " + modelData.id + "  " + (modelData.ai.verdict === "fixed" ? "fixed" : "not applicable")
                                        + "  ·  " + modelData.ai.reason
                                        + (modelData.ai.source.startsWith("http") ? "  ·  " + modelData.ai.source : "")
                                    color: Theme.accent
                                    opacity: 0.8
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.milk ? 0 : 6
                visible: panel.auditor.current !== null
                SectionHead { title: "VULNERABLE PACKAGES"; n: panel.auditor.openItems.length }
                Repeater { model: panel.auditor.openItems; delegate: CveCard { count: panel.auditor.openItems.length } }
                DimText {
                    Layout.leftMargin: panel.out
                    visible: panel.auditor.openItems.length === 0
                    text: panel.auditor.current && panel.auditor.current.cves ? "No open CVEs" : "The last audit ran without the CVE scan"
                }
            }

            // ---- The audit's other checks ----
            component Findings: ColumnLayout {
                id: group
                property string title: ""
                property var rows: []
                Layout.fillWidth: true
                spacing: Theme.milk ? 0 : 6
                visible: rows.length > 0
                SectionHead { title: group.title; n: group.rows.length }
                Repeater {
                    model: group.rows
                    delegate: Ruled {
                        id: finding
                        required property var modelData
                        required property int index
                        last: index === group.rows.length - 1
                        textAt: findingRow.anchors.leftMargin + 28
                        Layout.fillWidth: true
                        implicitHeight: findingRow.implicitHeight + 30
                        box: panel.cardBg
                        RowLayout {
                            id: findingRow
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.milk ? 14 : 20 }
                            spacing: 16
                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 6
                                implicitWidth: 12; implicitHeight: 12; radius: 6
                                color: panel.auditor.statusColor(finding.modelData.status)
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: finding.modelData.title
                                        color: Theme.text
                                        font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                                    }
                                    // What this finding costs the score
                                    DimText {
                                        visible: (finding.modelData.penalty || 0) > 0
                                        text: "−" + (finding.modelData.penalty || 0)
                                        color: panel.auditor.statusColor(finding.modelData.status)
                                        font { pixelSize: Theme.fontCaption; bold: true }
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: finding.modelData.summary
                                    color: Theme.text
                                    wrapMode: Text.WordWrap
                                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                                }
                                Repeater {
                                    model: finding.modelData.detail
                                    delegate: Text {
                                        required property string modelData
                                        Layout.fillWidth: true
                                        text: "·  " + modelData
                                        color: Theme.textDim
                                        wrapMode: Text.WordWrap
                                        font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Findings { title: "ISSUES"; rows: panel.auditor.byStatus(["fail"]) }
            Findings { title: "WARNINGS"; rows: panel.auditor.byStatus(["warn"]) }

            Findings { title: "NOT COVERED"; rows: panel.auditor.coverage }

            // Passed: the titles as chips, the details on demand
            ColumnLayout {
                readonly property var rows: panel.auditor.byStatus(["ok", "info"])
                id: passed
                Layout.fillWidth: true
                spacing: 6
                visible: rows.length > 0
                SectionHead {
                    title: "PASSED"; n: passed.rows.length; folds: true; open: panel.showPassed
                    onToggled: panel.showPassed = !panel.showPassed
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.leftMargin: panel.out
                    visible: !panel.showPassed
                    spacing: Theme.milk ? 0 : 8
                    Repeater {
                        model: passed.rows
                        delegate: Plate {
                            id: chip
                            required property var modelData
                            implicitWidth: chipRow.implicitWidth + 26
                            implicitHeight: 34
                            radius: Theme.pill
                            color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : panel.cardBg
                            RowLayout {
                                id: chipRow
                                anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: Theme.milk ? 0 : 13 }
                                spacing: 8
                                Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: panel.auditor.statusColor(chip.modelData.status) }
                                DimText { text: chip.modelData.title; font.pixelSize: Theme.fontCaption - 1 }
                            }
                        }
                    }
                }
                Repeater {
                    model: panel.showPassed ? passed.rows : []
                    delegate: RowLayout {
                        id: ok
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        spacing: 16
                        Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: panel.auditor.statusColor(ok.modelData.status) }
                        Text { text: ok.modelData.title; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true } }
                        DimText { Layout.fillWidth: true; text: ok.modelData.summary }
                    }
                }
            }

            // Matches that turned out to be nothing, or are fixed already
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: panel.auditor.closedItems.length > 0
                SectionHead {
                    title: "FIXED OR NOT AFFECTED"; n: panel.auditor.closedItems.length; folds: true; open: panel.showClosed
                    onToggled: panel.showClosed = !panel.showClosed
                }
                Repeater { model: panel.showClosed ? panel.auditor.closedItems : []; delegate: CveCard { count: panel.auditor.closedItems.length } }
            }

            DimText {
                Layout.fillWidth: true
                Layout.leftMargin: panel.out
                Layout.rightMargin: panel.out
                visible: panel.auditor.current !== null
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
                text: "vulnix matches CVEs by package name and version. A CVE named in a nixpkgs patch counts as patched, and Claude checks the rest, clearing one only when it is certain - and never on its own when CISA lists the CVE as used in attacks. Those count whatever their severity. For them, and from high severity on, an update looks for a fix that nixpkgs does not ship yet and builds it here. The kernel's CVEs come from its developers, through OSV."
                font.pixelSize: Theme.fontCaption - 3
            }
        }
    }
}

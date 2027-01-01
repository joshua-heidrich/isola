// =============================================================================
// AI side of the System sheet: which providers are connected and with which
// model, what the security scan asks of which model and what it sends for
// that, and every request of the last weeks. A click on a provider makes it
// the one new chats use.
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../../theme"
import "../../services"
import ".."
import "../monitor"

Item {
    id: panel

    required property var status       // AiStatus scope
    required property var auditor      // SecurityAudit scope
    required property var backend      // SoftwareUpdate scope (ago)
    property color cardBg: "transparent"
    property real overrun: 0

    readonly property var last: auditor.current?.cves?.ai ?? null
    readonly property color quiet: Theme.trace(Theme.text, 0.25)

    readonly property var tasks: [
        { k: "review", icon: "󰒃", title: "Weighs every CVE match",
          sent: "Name, version and build flags of the package, the names and headers of its nixpkgs patches, the descriptions of the CVEs" },
        { k: "search", icon: "󰍉", title: "Looks for the fix of a severe CVE",
          sent: "Name and version of the package, the CVE, commit titles from the project's public repository" },
        { k: "check", icon: "󰄬", title: "Checks that a patch fixes the CVE",
          sent: "The CVE and the public patch" }
    ]
    function taskOf(k) { return tasks.find(t => t.k === k) ?? tasks[0]; }
    function dollars(v) { return "$" + v.toFixed(v > 0 && v < 0.1 ? 3 : 2); }

    component Dot: Rectangle {
        implicitWidth: 10; implicitHeight: 10; radius: 5
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    component Words: Text {
        color: Theme.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }
    component Head: RowLayout {
        id: head
        property string title: ""
        property string note: ""
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        spacing: 16
        Eyebrow { text: head.title; accent: true }
        DimText {
            Layout.fillWidth: true
            text: head.note
            font.pixelSize: Theme.fontCaption - 2
        }
    }
    component Count: ColumnLayout {
        id: count
        property string value: ""
        property string label: ""
        spacing: 0
        Text {
            text: count.value
            color: Theme.text
            font { family: Theme.font; pixelSize: 28; bold: true }
        }
        DimText { text: count.label; font.pixelSize: Theme.fontCaption - 2 }
    }

    ScrollPill {
        flickable: body
        anchors { top: body.top; bottom: body.bottom; left: body.right; leftMargin: (44 - width) / 2 }
    }
    EdgeFade {
        flickable: body
        z: 1
        anchors { left: body.left; right: body.right; bottom: body.bottom }
    }
    Flickable {
        id: body
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight
        bottomMargin: panel.overrun
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id: col
            width: body.width
            spacing: 30

            // ---- Who the chats talk to ----
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Head {
                    title: "CHATS"
                    note: Settings.ai ? "New chats go to the one selected here. Each tool signs in to its own vendor, Sukashi has no account in between."
                        : "Off. sukashi.ai.enable adds the chats to the launcher and the bar."
                }
                GridLayout {
                    Layout.fillWidth: true
                    visible: Settings.ai
                    columns: 4
                    uniformCellWidths: true
                    columnSpacing: 14
                    Repeater {
                        model: Settings.ai ? panel.status.providers : []
                        delegate: Plate {
                            id: card
                            required property var modelData
                            readonly property bool on: SystemState.aiProvider === modelData.key
                            readonly property bool usable: modelData.installed
                            Layout.fillWidth: true
                            implicitHeight: cardCol.implicitHeight + 44
                            radius: Theme.slab(22)
                            // Milk: only the chosen one lies on a pane, the others on the sheet
                            color: Theme.milk ? Qt.alpha(Theme.card, on ? Theme.card.a : 0) : panel.cardBg
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            border { width: 2; color: on && !Theme.milk ? Theme.accent : "transparent" }
                            Behavior on border.color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            scale: cardArea.pressed ? 0.97 : 1
                            Behavior on scale { Spring { kind: "press" } }
                            HoverCard { visible: card.usable && !Theme.milk; reach: 220 }
                            HoverField { visible: Theme.milk; active: Theme.milk && card.usable && !card.on && cardArea.containsMouse; radius: card.radius }
                            ColumnLayout {
                                id: cardCol
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 22 }
                                spacing: 4
                                opacity: card.usable ? 1 : 0.55
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.bottomMargin: 8
                                    spacing: 12
                                    Item {
                                        implicitWidth: 26; implicitHeight: 26
                                        Image {
                                            id: logo
                                            anchors.fill: parent
                                            visible: false
                                            source: SystemState.aiProviderLogos[card.modelData.key] ?? ""
                                            sourceSize: Qt.size(52, 52)
                                            fillMode: Image.PreserveAspectFit
                                        }
                                        MultiEffect {
                                            anchors.fill: parent
                                            source: logo
                                            visible: logo.source != ""
                                            colorization: 1
                                            colorizationColor: Theme.text
                                        }
                                        Words {
                                            anchors.centerIn: parent
                                            visible: logo.source == ""
                                            text: "󰞷"
                                            font.pixelSize: 24
                                        }
                                    }
                                    Words {
                                        Layout.fillWidth: true
                                        text: card.modelData.vendor
                                        font { pixelSize: Theme.fontBody; bold: true }
                                    }
                                    Words {
                                        visible: card.on
                                        text: "󰄬"
                                        color: Theme.accent
                                        font { pixelSize: 22; bold: true }
                                    }
                                }
                                Words {
                                    Layout.fillWidth: true
                                    text: card.modelData.model !== "" ? panel.status.name(card.modelData.model) : "Default model"
                                    font.bold: true
                                }
                                DimText {
                                    Layout.fillWidth: true
                                    text: card.modelData.tool + (card.modelData.version !== "" ? " " + card.modelData.version : "")
                                    font.pixelSize: Theme.fontCaption - 2
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 8
                                    spacing: 10
                                    Dot { color: card.modelData.signedIn ? panel.auditor.statusColor("ok") : panel.quiet }
                                    DimText {
                                        Layout.fillWidth: true
                                        text: panel.status.state(card.modelData)
                                        font.pixelSize: Theme.fontCaption - 2
                                    }
                                }
                            }
                            MouseArea {
                                id: cardArea
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: card.usable
                                onClicked: SystemState.setAiProvider(card.modelData.key)
                            }
                        }
                    }
                }
            }

            // ---- What works without being asked ----
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: panel.status.loaded
                Head {
                    title: "SECURITY SCAN"
                    note: "Runs on its own with every scan, and always with Claude Code, whichever provider the chats use."
                }
                Plate {
                    Layout.fillWidth: true
                    implicitHeight: scanCol.implicitHeight + (Theme.milk ? 16 : 48)
                    radius: Theme.slab(22)
                    color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : panel.cardBg
                    ColumnLayout {
                        id: scanCol
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.milk ? 0 : 24 }
                        spacing: 20
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 40
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Words {
                                    Layout.fillWidth: true
                                    text: panel.status.scanReady ? panel.status.scanModel : "Off"
                                    font { pixelSize: 28; bold: true }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Dot { color: panel.status.scanReady ? panel.auditor.statusColor("ok") : panel.quiet }
                                    DimText {
                                        Layout.fillWidth: true
                                        text: !panel.status.scanner ? ""
                                            : panel.status.scanReady ? "Claude Code  ·  " + panel.status.state(panel.status.scanner)
                                            : "Claude Code: " + panel.status.state(panel.status.scanner).toLowerCase() + "  ·  the scan lists its matches unjudged"
                                        font.pixelSize: Theme.fontCaption - 2
                                    }
                                }
                            }
                            Count { visible: panel.last !== null; value: panel.last?.reviewed ?? 0; label: "CVEs judged" }
                            Count { visible: panel.last !== null; value: panel.last?.affected ?? 0; label: "confirmed" }
                            Count { visible: panel.last !== null; value: panel.last?.cleared ?? 0; label: "cleared" }
                            Count { visible: panel.last !== null; value: panel.last?.unclear ?? 0; label: "uncertain" }
                        }
                        Repeater {
                            model: panel.tasks
                            delegate: RowLayout {
                                id: task
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 16
                                Words { Layout.alignment: Qt.AlignTop; text: task.modelData.icon; color: Theme.accent; font.pixelSize: 22 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Words { Layout.fillWidth: true; text: task.modelData.title; font.bold: true }
                                    DimText {
                                        Layout.fillWidth: true
                                        text: "Sent: " + task.modelData.sent
                                        wrapMode: Text.WordWrap
                                        elide: Text.ElideNone
                                        font.pixelSize: Theme.fontCaption - 2
                                    }
                                }
                            }
                        }
                        DimText {
                            Layout.fillWidth: true
                            text: "It can search the web and nothing else: no files, no commands, no settings. A CVE is only cleared when the model is certain, and one that attackers already use needs a second source."
                            wrapMode: Text.WordWrap
                            elide: Text.ElideNone
                            font.pixelSize: Theme.fontCaption - 2
                        }
                    }
                }
            }

            // ---- The log ----
            ColumnLayout {
                id: log
                readonly property var scan: panel.status.scan
                Layout.fillWidth: true
                spacing: 6
                visible: panel.status.loaded
                Head {
                    title: "REQUESTS"
                    note: !log.scan ? "" : log.scan.requests === 0 ? "None in the last " + log.scan.days + " days"
                        : panel.backend.plural(log.scan.requests, "request") + " in " + log.scan.days + " days"
                            + (log.scan.failed ? "  ·  " + log.scan.failed + " failed" : "")
                            + "  ·  worth " + panel.dollars(log.scan.cost) + " at API prices, a subscription covers them"
                }
                Repeater {
                    model: log.scan?.recent ?? []
                    delegate: RowLayout {
                        id: row
                        required property var modelData
                        readonly property bool failed: modelData.error !== ""
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.milk ? 0 : 8
                        Layout.preferredHeight: 38
                        spacing: 16
                        Words { text: panel.taskOf(row.modelData.task).icon; color: row.failed ? Theme.danger : Theme.accent; font.pixelSize: 20 }
                        Words { Layout.preferredWidth: 330; text: row.modelData.about }
                        DimText {
                            Layout.fillWidth: true
                            text: row.failed ? row.modelData.error : panel.taskOf(row.modelData.task).title
                            color: row.failed ? Theme.danger : Theme.textDim
                        }
                        DimText { text: row.modelData.model !== "" ? panel.status.name(row.modelData.model) : "" }
                        DimText { Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight; text: panel.dollars(row.modelData.cost) }
                        DimText { Layout.preferredWidth: 130; horizontalAlignment: Text.AlignRight; text: panel.backend.ago(row.modelData.time) }
                    }
                }
            }
        }
    }
}

// =============================================================================
// Passwords island (Dynamic Island from the bar's tools pill, SUPER SHIFT -).
// The Google passwords, read from Chrome's local copy by passwords.py: a
// search capsule, one row per site + account (letter disc, site, account),
// a selection glow that glides between rows. Enter copies the password -
// the disc morphs into a check and a hairline drains over the 30 s the
// clipboard keeps it (the helper wipes it and keeps it out of the history).
// Shift+Enter copies the account, Tab reveals the password inline, Escape
// closes (IslandPanel). Mouse: left click = password, right = account,
// middle = reveal. Nothing secret is held here beyond a reveal.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

IslandPanel {
    id: vault
    readonly property alias results: filtered
    sign: "passwords"

    readonly property int rowH: 60
    readonly property int maxRows: 7
    readonly property string helper: Theme.scripts + "/passwords.py"

    panelWidth: 560
    // Neighboring system pill sits to the right - grow left instead
    expandLeft: true
    panelHeight: col.implicitHeight + 40
    cascade: col

    property var entries: []          // [{id, host, user, used}] - no secrets
    property string query: ""
    property string status: "loading" // "" | "loading" | "locked" | "error"
    property int copiedId: -1         // entry whose secret is on the clipboard
    property string copiedKind: ""    // "password" | "user"
    property int revealId: -1
    property string revealText: ""
    property real drain: 0            // 1 -> 0 while the clipboard holds the password
    property int clearAfter: 30

    property Item stageList: null        // the one of a scene (Looks.scene)
    readonly property var current: (stageList ?? list).currentItem?.modelData ?? null
    readonly property int rows: Math.min(maxRows, Math.max(1, filtered.values.length))

    onAboutToOpen: {
        search.clear();
        revealId = -1;
        revealText = "";
        status = "loading";
        listProc.running = true;
    }
    // The capsule's text field takes the keyboard once the box has expanded
    onExpandedChanged: if (expanded) search.takeFocus()

    // ---- Data: the site/account list (fast, no decryption) ----
    Process {
        id: listProc
        command: ["python3", vault.helper, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    vault.entries = JSON.parse(text);
                    vault.status = "";
                } catch (e) {
                    vault.status = "error";
                }
            }
        }
        onExited: code => { if (code !== 0) vault.status = code === 3 ? "locked" : "error"; }
    }

    // Copy actions: the helper decrypts one entry and owns the clipboard
    // lifecycle (history watcher paused, wipe after clearAfter seconds)
    Process {
        id: actProc
        property int entryId: -1
        property string kind: "password"
        command: ["python3", vault.helper, kind === "user" ? "copy-user" : "copy", String(entryId)]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    if (!r.ok) return;
                    vault.copiedId = actProc.entryId;
                    vault.copiedKind = actProc.kind;
                    if (actProc.kind === "password") {
                        vault.clearAfter = r.clearAfter || 30;
                        drainAnim.restart();
                    } else {
                        drainAnim.stop();
                        vault.drain = 0;
                        userFade.restart();
                    }
                } catch (e) {}
            }
        }
        onExited: code => { if (code === 3) vault.status = "locked"; }
    }
    Process {
        id: showProc
        property int entryId: -1
        command: ["python3", vault.helper, "show", String(entryId)]
        stdout: StdioCollector {
            onStreamFinished: {
                vault.revealId = showProc.entryId;
                vault.revealText = text;
            }
        }
    }

    // debug/scripting: type into the open island (qs ipc call passwords search foo)
    function setQuery(q) { search.setText(q); }

    function copy(kind) {
        const e = current;
        if (!e) return;
        actProc.entryId = e.id;
        actProc.kind = kind;
        actProc.running = true;
    }
    function toggleReveal() {
        const e = current;
        if (!e) return;
        if (revealId === e.id) { revealId = -1; revealText = ""; return; }
        showProc.entryId = e.id;
        showProc.running = true;
    }

    // The hairline drains over the clipboard lifetime, then the row settles
    NumberAnimation {
        id: drainAnim
        target: vault
        property: "drain"
        from: 1
        to: 0
        duration: vault.clearAfter * 1000
        onFinished: { vault.copiedId = -1; vault.copiedKind = ""; }
    }
    // A copied account name is not wiped - the check just lingers briefly
    Timer {
        id: userFade
        interval: 2500
        onTriggered: if (vault.copiedKind === "user") { vault.copiedId = -1; vault.copiedKind = ""; }
    }

    // ---- Search: prefix on the site wins, then contains, then subsequence ----
    function score(e, q) {
        const h = e.host.toLowerCase(), u = e.user.toLowerCase();
        if (h.startsWith(q)) return 3;
        if (h.includes(q) || u.includes(q)) return 2;
        let i = 0;
        for (const c of h + " " + u) if (c === q[i] && ++i === q.length) return 1;
        return 0;
    }
    ScriptModel {
        id: filtered
        values: {
            const q = vault.query.trim().toLowerCase();
            if (q === "") return vault.entries;
            return vault.entries
                .map((e, i) => ({ e: e, s: vault.score(e, q), i: i }))
                .filter(x => x.s > 0)
                .sort((a, b) => b.s - a.s || a.i - b.i)
                .map(x => x.e);
        }
    }

    ColumnLayout {
        id: col
        anchors { top: parent.top; left: parent.left; right: parent.right }
        anchors.margins: 20
        spacing: 12

        // ---- Header: eyebrow + quiet count ----
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            Eyebrow { text: "PASSWORDS" }
            Item { Layout.fillWidth: true }
            Text {
                text: vault.entries.length + "  ·  Google"
                color: Theme.textDim
                opacity: vault.status === "" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow }
            }
        }

        // ---- Search capsule ----
        SearchPill {
            id: search
            Layout.fillWidth: true
            implicitHeight: 48
            placeholder: "Search sites or accounts…"
            onTextChanged: {
                vault.query = text;
                list.currentIndex = 0;
            }
            onKeyPressed: ev => {
                if (ev.key === Qt.Key_Down) {
                    list.incrementCurrentIndex();
                } else if (ev.key === Qt.Key_Up) {
                    list.decrementCurrentIndex();
                } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                    vault.copy(ev.modifiers & Qt.ShiftModifier ? "user" : "password");
                } else if (ev.key === Qt.Key_Tab) {
                    vault.toggleReveal();
                } else return;   // Escape and typing stay with the field / island
                ev.accepted = true;
            }
        }

        // ---- Rows ----
        Item {
            Layout.fillWidth: true
            implicitHeight: vault.rows * vault.rowH
            Behavior on implicitHeight { Spring { kind: "snappy" } }

            ListView {
                id: list
                anchors.fill: parent
                clip: true
                model: filtered
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                preferredHighlightBegin: 0
                preferredHighlightEnd: height
                highlightRangeMode: ListView.ApplyRange
                opacity: vault.status === "" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                onCurrentIndexChanged: { vault.revealId = -1; vault.revealText = ""; }

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool current: index === list.currentIndex
                    readonly property bool copied: modelData.id === vault.copiedId
                    readonly property bool revealed: modelData.id === vault.revealId
                    width: list.width
                    height: vault.rowH

                    HoverField { selection: true; active: row.current && vault.status === ""; radius: Theme.corner(16) }
                    HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = row.index }
                    // Mouse mirrors the keys: left = password, right = account, middle = reveal
                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        onTapped: { list.currentIndex = row.index; vault.copy("password"); }
                    }
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: { list.currentIndex = row.index; vault.copy("user"); }
                    }
                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        onTapped: { list.currentIndex = row.index; vault.toggleReveal(); }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 14
                        spacing: 14

                        // Letter disc: the site's initial, becomes a check while copied
                        Plate {
                            Layout.preferredWidth: 40
                            glassSelected: row.copied || selectionFade.running
                            Layout.preferredHeight: 40
                            radius: Theme.corner(13)
                            color: row.copied ? Theme.fill
                                : Theme.veil(Theme.accent, row.current ? 0.22 : 0.12)
                            Behavior on color { ColorAnimation { id: selectionFade; duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            scale: row.copied ? 1.08 : 1
                            Behavior on scale { Spring { kind: "press" } }

                            Text {
                                anchors.centerIn: parent
                                text: row.modelData.host.charAt(0).toUpperCase()
                                color: Theme.accent
                                opacity: row.copied ? 0 : 1
                                Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                                font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "󰄬"
                                color: Theme.accentFg
                                opacity: row.copied ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                                font { family: Theme.font; pixelSize: Theme.fontBody + 2 }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.host
                                color: Theme.text
                                elide: Text.ElideRight
                                font { family: Theme.font; pixelSize: Theme.fontBody - 2; bold: true }
                            }
                            // Account, or the revealed password in its place
                            Text {
                                Layout.fillWidth: true
                                text: row.revealed ? vault.revealText : row.modelData.user
                                color: row.revealed ? Theme.accent : Theme.textDim
                                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                elide: Text.ElideRight
                                font {
                                    family: Theme.font
                                    pixelSize: Theme.fontCaption - 1
                                    letterSpacing: row.revealed ? 1.5 : 0
                                }
                            }
                        }

                        // Right cue: what Enter does here, or what just happened
                        Text {
                            text: row.copied
                                ? (vault.copiedKind === "user" ? "account copied" : "copied")
                                : (row.revealed ? "⇥ hide" : "↵")
                            color: row.copied ? Theme.accent : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            opacity: row.copied || row.current ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                            font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: row.copied }
                        }
                    }
                }
            }

            // First read of the list still running
            Column {
                anchors { left: parent.left; right: parent.right; leftMargin: 18; verticalCenter: parent.verticalCenter }
                visible: vault.status === "loading" && vault.entries.length === 0
                spacing: 8
                Skeleton { width: 180 }
                Skeleton { width: 260; height: 12; step: 1 }
            }

            // Empty / locked / error states, centered in the rows area
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6
                opacity: vault.status !== "loading" && (vault.status !== "" || filtered.values.length === 0) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: vault.status === "locked" ? "󰌾"
                        : vault.status === "error" ? "󰀦"
                        : vault.status === "loading" ? "" : "󰍉"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: 26 }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: vault.status === "locked" ? "Keyring locked"
                        : vault.status === "error" ? "Could not read Chrome's passwords"
                        : vault.status === "loading" ? "" : "No match"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
            }
        }

        // ---- Footer: key hints, or the clipboard countdown ----
        Item {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            implicitHeight: 26
            readonly property bool counting: vault.copiedKind === "password" && vault.copiedId >= 0

            KeyHints {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                hints: [["↵", "password"], ["⇧ ↵", "account"], ["⇥", "reveal"]]
                opacity: parent.counting ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            }
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Copied  ·  clipboard clears in " + Math.ceil(vault.drain * vault.clearAfter) + " s"
                color: Theme.accent
                opacity: parent.counting ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true }
            }
            // The draining hairline
            Rectangle {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                height: 3
                radius: Theme.pill
                width: parent.width * vault.drain
                color: Theme.accent
                opacity: parent.counting ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            }
        }
    }
}

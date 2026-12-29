// =============================================================================
// The right side of the System scene: what a restart brings, the updates, what is
// vulnerable and how it gets fixed, the AI and the programs. All of it is one kind
// of line: a figure, a name, and under it what there is to say; a click opens the
// rest. Typing searches every package.
// `backend` is the SoftwareUpdate scope. What the lines say comes from the same
// data as the sheet of the other looks (modules/update).
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"
import "../services"
import "../modules/update"

FocusScope {
    id: lists

    required property var backend
    readonly property var auditor: backend.auditor
    property string query: ""
    signal dismissed()

    readonly property var packages: backend.packages
    readonly property var updates: packages.filter(p => p.to !== "")
    readonly property var gained: backend.gain?.packages ?? []
    readonly property string scope: query !== "" ? "all" : backend.tab !== "" ? backend.tab : gained.length > 0 ? "restart" : backend.pending > 0 ? "updates" : "programs"
    readonly property var tabs: [
        ...(gained.length > 0 ? [["restart", "Restart", gained.length]] : []),
        ["updates", "Updates", updates.length], ["security", "Security", auditor.openItems.length], ["ai", "AI", ai.connected],
        ["programs", "Programs", packages.filter(p => p.kind !== "library").length]
    ]
    property var opened: ({})
    function takeFocus() { ask.forceActiveFocus(); }
    AiStatus { id: ai }
    onScopeChanged: { list.positionViewAtBeginning(); if (scope === "ai") ai.refresh(); }

    // ---- What the lines say: { k, fig, tone, title, tail, tailTone, sub, more: [], act, head } ----
    readonly property var routes: ({
        next: "comes with the next update", build: "is built here with the next update", built: "built here", has: "a false alarm, this version has the fix",
        wait: "waits for its next release", none: "no fix yet"
    })
    function said(p) {
        return { k: p.name + p.version, title: p.name, sub: "", tail: p.version + (p.to ? "" : ""), to: p.to ?? "", more: [],
            fig: "", fixes: p.fixes > 0 ? p.fixes + (p.fixes === 1 ? " hole closed" : " holes closed") : "" };
    }
    function hole(i) {
        const r = auditor.routeOf(i), n = i.cves.length;
        const left = r ? r.left.reduce((sum, l) => sum + l.cves.length, 0) : 0;
        const parts = [n + (n === 1 ? " open hole" : " open holes")];
        if (r) parts.push(r.vendor && r.route === "build" ? "comes from its vendor with the next update" : routes[r.route] ?? "");
        else if (!auditor.severe(i)) parts.push("none of them severe, waits for nixpkgs");
        else if (auditor.searching) parts.push("looking for a fix");
        if (left && r.route !== "none" && r.route !== "wait") parts.push(left + " stay open");
        return { k: "cve" + i.pname + i.version, fig: i.score > 0 ? i.score.toFixed(1) : "–", tone: auditor.severe(i) ? Theme.level(i.score >= 9 || auditor.exploited(i) ? 1 : 0.65) : Theme.text,
            title: i.pname, tail: i.version, to: r && r.route !== "none" && r.route !== "wait" ? r.to ?? "" : "", fixes: auditor.exploited(i) ? "used in attacks" : "", alarm: true,
            sub: parts.filter(x => x).join(", "),
            more: [...(r ? r.left.map(l => l.cves.join(", ") + ": " + l.why) : []), auditor.aiSummary(i),
                ...i.cves.slice(0, 12).map(c => c.id + (c.score > 0 ? "  " + c.score.toFixed(1) : "") + "  " + c.description),
                n > 12 ? "and " + (n - 12) + " more" : ""].filter(x => x) };
    }
    function finding(c) {
        return { k: "f" + c.id + c.title, fig: c.penalty > 0 ? "−" + c.penalty : "󰄬", tone: auditor.statusColor(c.status), title: c.title, sub: c.summary, more: c.detail ?? [] };
    }
    readonly property var lines: {
        if (query !== "") {
            const q = query.toLowerCase(), hits = packages.filter(p => p.name.toLowerCase().includes(q));
            const rank = p => (p.name.toLowerCase().startsWith(q) ? 0 : 2) + (p.kind === "library" ? 1 : 0);
            return hits.sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name)).map(said);
        }
        if (scope === "restart") return gained.slice().sort((a, b) => (b.fixes || 0) - (a.fixes || 0)).map(said);
        if (scope === "updates") return updates.length ? updates.map(said) : [{ k: "none", title: "Nothing waits", sub: backend.checking ? "Looking right now" : "", more: [] }];
        if (scope === "programs") return packages.filter(p => p.kind !== "library").map(said);
        if (scope === "ai") return [
            ...ai.providers.map(p => ({ k: p.key, fig: SystemState.aiProvider === p.key ? "󰄬" : "", tone: Theme.accent, title: p.vendor, dim: !p.signedIn, tail: p.model ? ai.name(p.model) : "",
                sub: p.tool + (p.version ? " " + p.version : "") + ", " + ai.state(p).replace(/\s*·\s*/g, " as ").toLowerCase(), more: [], act: p.installed ? () => SystemState.setAiProvider(p.key) : null })),
            ...(ai.loaded ? [{ k: "scan", fig: ai.scanReady ? "󰒃" : "", tone: Theme.level(0), title: "The security scan", tail: ai.scanReady ? ai.scanModel : "without AI",
                sub: ai.scan.requests === 0 ? "nothing asked in " + ai.scan.days + " days" : backend.plural(ai.scan.requests, "request") + " in " + ai.scan.days + " days, worth $" + ai.scan.cost.toFixed(2) + " at API prices",
                more: ["Weighs every match between a package and a known hole, looks for the fix of a severe one and checks that a patch closes it.",
                    "It sends names, versions and build flags of packages, the descriptions of the holes and public patches. It can search the web and nothing else: no files, no commands, no settings.",
                    ...(ai.scan.recent ?? []).slice(0, 10).map(r => r.about + ", " + backend.ago(r.time) + (r.error ? ", " + r.error : ""))] }] : [])
        ];
        const c = auditor.current;
        return [
            ...(auditor.running ? [{ k: "run", fig: Math.round(100 * auditor.progressFrac), tone: Theme.accent, title: "Looking", sub: auditor.progressCheck, more: [] }] : []),
            ...(!c && !auditor.running ? [{ k: "never", title: "Not looked at yet", sub: "The next update does it", more: [] }] : []),
            ...auditor.openItems.map(hole),
            ...(c && auditor.openItems.length === 0 ? [{ k: "clean", fig: "󰄬", tone: Theme.level(0), title: "No open holes", sub: "", more: [] }] : []),
            ...auditor.byStatus(["fail"]).map(finding), ...auditor.byStatus(["warn"]).map(finding), ...auditor.coverage.map(finding),
            ...auditor.byStatus(["ok", "info"]).map(finding),
            ...(auditor.closedItems.length ? [{ k: "closed", fig: auditor.closedItems.length, tone: Theme.text, title: "Fixed or not affected", sub: "", more: auditor.closedItems.map(i => i.pname + "  " + i.version) }] : [])
        ];
    }

    // ---- What there is ----
    Row {
        id: head
        spacing: 64
        height: 80
        opacity: lists.query === "" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Repeater {
            model: lists.tabs
            Item {
                id: tab
                required property var modelData
                readonly property bool on: lists.scope === modelData[0]
                width: tabRow.width; height: 80
                Row {
                    id: tabRow
                    height: 80
                    spacing: 14
                    Word { id: tabName; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData[1]; size: 48; dim: !tab.on }
                    Word { anchors.baseline: tabName.baseline; text: tab.modelData[2]; size: 28; dim: true }
                }
                Touch { of: tabRow; room: 8; onClicked: lists.backend.tab = tab.modelData[0] }
            }
        }
    }
    Ask {
        id: ask
        width: parent.width; height: 80
        size: 56
        hint: ""
        opacity: lists.query === "" ? 0.004 : 1
        text: lists.query
        onEdited: t => lists.query = t
        onKeyed: ev => {
            if (ev.key === Qt.Key_Escape) { if (lists.query !== "") { lists.query = ""; ask.text = ""; } else lists.dismissed(); }
            else if (ev.key === Qt.Key_Tab) { const i = lists.tabs.findIndex(t => t[0] === lists.scope); lists.query = ""; ask.text = ""; lists.backend.tab = lists.tabs[(i + 1) % lists.tabs.length][0]; }
            else if (ev.key === Qt.Key_Down) { roll.to = Math.min(list.contentHeight - 300, list.contentY + 400); roll.restart(); }
            else if (ev.key === Qt.Key_Up) { roll.to = Math.max(list.originY, list.contentY - 400); roll.restart(); }
            else return;
            ev.accepted = true;
        }
        // (the words above can be clicked through it)
        enabled: true
        z: lists.query === "" ? -1 : 1
    }

    ListView {
        id: list
        anchors { fill: parent; topMargin: 116 }
        model: lists.lines
        boundsBehavior: Flickable.DragOverBounds
        bottomMargin: 220
        spacing: 26
        reuseItems: false
        Spring { id: roll; target: list; property: "contentY"; kind: "glide" }
        delegate: Item {
            id: row
            required property var modelData
            readonly property bool wide: lists.scope === "security" || lists.scope === "ai"
            readonly property bool open: lists.opened[modelData.k] === true
            readonly property bool able: !!modelData.act || (modelData.more?.length ?? 0) > 0
            readonly property real place: y - list.contentY
            width: list.width
            height: words.height
            Behavior on height { Spring { kind: "glide" } }
            opacity: Math.max(0, Math.min(1, (place + height + 10) / 60, (list.height - place - 30) / 200))
            visible: opacity > 0.01
            Item {
                id: rowBody
                anchors.fill: parent
                transformOrigin: Item.Left
                Word { visible: row.wide; text: row.modelData.fig ?? ""; size: 48; tone: row.modelData.tone ?? Theme.text }
                Column {
                    id: words
                    x: row.wide ? 170 : 0
                    width: parent.width - x
                    spacing: 6
                    Item {
                        width: parent.width; height: 62
                        Word { id: name; width: Math.min(implicitWidth, 0.52 * parent.width); text: row.modelData.title; size: 46; dim: row.modelData.dim ?? false }
                        Word { id: was; anchors { left: name.right; leftMargin: 30; baseline: name.baseline } text: row.modelData.tail ?? ""; size: 32; dim: true; width: Math.min(implicitWidth, 420) }
                        Word { id: goes; anchors { left: was.right; leftMargin: 22; baseline: name.baseline } visible: text !== ""; text: row.modelData.to ? "→ " + row.modelData.to : ""; size: 32; tone: Theme.accent; width: Math.min(implicitWidth, 420) }
                        Word { anchors { left: goes.visible ? goes.right : was.right; leftMargin: 30; baseline: name.baseline } visible: text !== ""; text: row.modelData.fixes ?? ""; size: 32; tone: row.modelData.alarm ? Theme.level(1) : Theme.level(0) }
                    }
                    Word { width: parent.width; visible: text !== ""; text: row.modelData.sub ?? ""; size: 30; dim: true; wrapMode: Text.Wrap; maximumLineCount: row.open ? 8 : 2 }
                    Repeater {
                        model: row.open ? row.modelData.more : []
                        Word { required property string modelData; width: words.width; topPadding: 12; text: modelData; size: 26; dim: true; wrapMode: Text.Wrap; maximumLineCount: 6 }
                    }
                }
            }
            Touch {
                of: rowBody; near: 1.012; room: 0; enabled: row.able
                onClicked: {
                    if (row.modelData.act) { row.modelData.act(); return; }
                    const o = Object.assign({}, lists.opened); o[row.modelData.k] = !row.open; lists.opened = o;
                }
            }
        }
    }
}

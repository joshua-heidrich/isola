// =============================================================================
// Omnibox island (launcher button / SUPER+SPACE): one search field that
// runs everything.
//   - app search with fuzzy filter, opens as icon grid; Tab cycles icon
//     grid / grid by category / list (AppCell)
//   - no app match: the AI view (LauncherAiView) - open chats (Enter types
//     the query straight into the running TUI), recent sessions (resume with
//     the query) and a fresh chat, all provider-aware via SystemState
//   - clipboard mode (SUPER+V): history from cliphist, Enter copies
// Height follows the result count (50px per entry), capped at 1300px.
// Enter activates, arrows/Tab navigate, Escape closes (IslandPanel).
// =============================================================================
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../liquid"
import "../scenes"
import "../services"
import "./launcher"

IslandPanel {
    id: launcher
    sign: "launcher"
    scene: Component { LauncherScene { panel: launcher } }
    readonly property alias results: filteredModel
    property Item stageAi: null          // the AI view of the glass scene

    signal askAi(string prompt)
    signal resumeAi(string sessionId, string prompt)

    // Narrow enough to hug the content (single result column), like the
    // other islands
    // The plain icon grid is the wide one (7 columns); the category grid
    // and the list keep the narrow panel
    panelWidth: Theme.liquid ? (aiActive ? 1200 : gridApps || catApps ? 1500 : 900) : aiActive ? 1060 : gridApps ? 884 : 640
    panelHeight: {
        if (gridApps) {
            const rows = Math.ceil(Math.max(1, filteredModel.values.length) / gridCols);
            return Math.min(1300, chrome + rows * gridCellH);
        }
        if (catApps) {
            let h = 0;
            for (const s of catSections)
                h += catHeaderH + Math.ceil(s.entries.length / catCols) * gridCellH;
            return Math.min(1300, chrome + Math.max(gridCellH, h));
        }
        if (aiActive)
            return 620;
        return Math.min(1300,
            chrome + Math.max(1, filteredModel.values.length) * 50);
    }
    // Everything around the results: margins, search field, key hints
    readonly property int chrome: Theme.liquid ? 206 : 142
    focusTarget: input

    property string mode: "apps"   // "apps" | "clipboard"
    // Tab cycles the apps view: icon grid (default on every open) -> grid
    // by category -> list
    property string view: "grid"   // "list" | "grid" | "cats"
    readonly property var views: ["grid", "cats", "list"]
    function nextView() { view = views[(views.indexOf(view) + 1) % views.length]; }
    property string query: ""

    // The mark goes where the pointer goes, and goes out when it leaves the island.
    // What keys or typing marked stays, wherever the pointer is
    property string markedBy: ""        // "pointer", "keys", or nothing is marked
    readonly property bool marked: markedBy !== ""
    // Nothing is marked: the first arrow key marks the first one
    function mark() {
        if (marked) return false;
        grid.currentIndex = list.currentIndex = catIndex = 0;
        markedBy = "keys";
        return true;
    }
    property var clipEntries: []
    property bool clipReady: false    // cliphist has answered

    // Glass has no panel to fit into: it takes the room of the desk
    readonly property int gridCols: Theme.liquid ? 9 : 7   // plain icon grid
    readonly property int catCols: Theme.liquid ? 9 : 5    // grid by category
    readonly property int gridCellH: Theme.liquid ? 168 : 112
    readonly property int catHeaderH: 40
    readonly property bool gridApps: view === "grid" && mode === "apps" && !aiActive
    readonly property bool catApps: view === "cats" && mode === "apps" && !aiActive
    // No app matches the query -> the AI view takes over (isola.ai.enable),
    // Enter asks the active provider
    readonly property bool aiActive:
        Settings.ai && mode === "apps" && query.trim().length > 0
        && filteredModel.values.length === 0

    // Entry ids OnlyShowIn/NotShowIn rules exclude on this desktop
    // (Quickshell's DesktopEntries does not apply them itself)
    property var hiddenIds: ({})
    Process {
        id: hiddenProc
        command: ["python3", Theme.scripts + "/launcher-hidden.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const ids = {};
                for (const line of text.split("\n")) if (line !== "") ids[line] = true;
                launcher.hiddenIds = ids;
            }
        }
    }

    // ---- Category view: apps grouped by their main XDG category ----
    // First match in this order decides the group (a browser is Network,
    // a terminal is System, ...); anything without a known category is Other
    readonly property var catOrder: [
        ["Development", "Development"], ["Game", "Games"], ["Graphics", "Graphics"],
        ["AudioVideo", "Media"], ["Audio", "Media"], ["Video", "Media"],
        ["Network", "Internet"], ["Office", "Office"], ["Education", "Science"],
        ["Science", "Science"], ["Settings", "Settings"], ["System", "System"],
        ["Utility", "Utilities"]
    ]
    function categoryOf(e) {
        const cats = e.categories ?? [];
        for (const [key, title] of catOrder)
            if (cats.indexOf(key) !== -1) return title;
        return "Other";
    }
    // [{title, entries: [{e, flat}]}] in catOrder order; flat = keyboard index
    readonly property var catSections: {
        const groups = {};
        for (const e of filteredModel.values) {
            const t = categoryOf(e);
            (groups[t] = groups[t] || []).push(e);
        }
        const titles = [];
        for (const [, t] of catOrder) if (groups[t] && titles.indexOf(t) === -1) titles.push(t);
        if (groups["Other"]) titles.push("Other");
        const out = [];
        let flat = 0;
        for (const t of titles)
            out.push({ title: t, entries: groups[t].map(e => ({ e: e, flat: flat++ })) });
        return out;
    }
    readonly property var catFlat: {
        const out = [];
        for (const s of catSections) for (const x of s.entries) out.push(x.e);
        return out;
    }
    property int catIndex: 0

    // The mode is set by the opener before openFrom(); every open starts
    // with an empty query and (in apps mode) fresh desktop/AI context data
    onAboutToOpen: {
        input.text = "";
        view = "grid";
        // The last thing copied is what one mostly wants, the first app of all is not
        list.currentIndex = 0;
        markedBy = mode === "clipboard" ? "keys" : "";
        if (mode === "apps") {
            hiddenProc.running = true;   // desktop files may have changed
            aiSessProc.running = Settings.ai;
            aiChatsProc.running = Settings.ai;
        }
    }

    function openApps(r) {
        mode = "apps";
        openFrom(r);
    }
    function toggleApps(r) {
        if (shown && expanded && mode === "apps") close();
        else openApps(r);
    }
    function openClipboard(r) {
        mode = "clipboard";
        clipProc.running = true;
        openFrom(r);
    }

    // debug/scripting: type into the open launcher (qs ipc call launcher search foo)
    function setQuery(q) { input.text = q; }

    // ---- AI contexts ----
    // Open chat windows (org.ai.panel) - Enter types the query into them
    property var aiChats: []
    // Recent chat sessions (ai-sessions.sh; Claude only)
    property var aiSessions: []
    readonly property var aiEntries: aiChats.concat([{
        kind: "new", id: "", title: "New chat with " + SystemState.aiProviderName, sub: ""
    }]).concat(aiSessions)

    Process {
        id: aiChatsProc
        command: [Theme.scripts + "/ai-chats.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const f = line.split("\t");
                    if (f.length >= 5 && f[0] !== "")
                        out.push({
                            kind: "chat", id: "", address: f[0],
                            pid: parseInt(f[1]), remote: f[3] === "1",
                            title: f[4],
                            sub: f[2] === "1" ? "working…"
                                : f[3] === "1" ? "open now"
                                : "no inline input — Enter jumps there"
                        });
                }
                launcher.aiChats = out;
            }
        }
    }

    Process {
        id: aiSessProc
        command: [Theme.scripts + "/ai-sessions.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const f = line.split("\t");
                    if (f.length >= 3 && f[0] !== "")
                        out.push({ kind: "resume", id: f[0], title: f[2], sub: f[1] });
                }
                launcher.aiSessions = out;
            }
        }
    }

    // ---- Transcript of the selected context (right pane) ----
    property string chatPreview: ""
    property bool previewLoading: false

    function loadPreview() {
        const e = aiActive ? aiEntries[(stageAi ?? aiView).currentIndex] : null;
        if (e && e.kind === "chat")
            transcriptProc.wanted = [String(e.pid)];
        else if (e && e.kind === "resume")
            transcriptProc.wanted = ["--session", e.id];
        else {
            chatPreview = "";
            previewLoading = false;
            return;
        }
        // Not the previous conversation under the new selection
        chatPreview = "";
        previewLoading = true;
        transcriptProc.next();
    }

    Process {
        id: transcriptProc
        property var args: []
        property var wanted: []
        // A selection made while it still reads another one comes next
        function next() {
            if (running) return;
            args = wanted;
            running = true;
        }
        command: [Theme.scripts + "/ai-transcript.sh"].concat(args)
        stdout: StdioCollector { id: transcript }
        onExited: {
            if (!launcher.previewLoading) return;
            if (args.join() !== wanted.join()) { Qt.callLater(next); return; }
            launcher.chatPreview = transcript.text.trim();
            launcher.previewLoading = false;
        }
    }

    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                launcher.clipReady = true;
                launcher.clipEntries = text.split("\n")
                    .filter(l => l.length > 0)
                    .map(l => {
                        const tab = l.indexOf("\t");
                        return { id: l.substring(0, tab), preview: l.substring(tab + 1).trim() };
                    });
            }
        }
    }

    ScriptModel {
        id: filteredModel
        values: {
            const q = launcher.query.trim().toLowerCase();

            if (launcher.mode === "clipboard") {
                return launcher.clipEntries.filter(e =>
                    q === "" || e.preview.toLowerCase().includes(q));
            }

            const all = [...DesktopEntries.applications.values]
                .filter(e => !e.noDisplay && !launcher.hiddenIds[e.id]);
            all.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
            if (q === "") return all;
            return all.filter(e =>
                (e.name || "").toLowerCase().includes(q)
                || (e.genericName || "").toLowerCase().includes(q)
                || (e.comment || "").toLowerCase().includes(q));
        }
    }

    function activate(entry) {
        if (launcher.aiActive) {
            const prompt = launcher.query.trim();
            if (entry.kind === "chat") {
                if (prompt !== "" && entry.remote) {
                    Quickshell.execDetached([Theme.scripts + "/ai-send.sh", String(entry.pid), prompt]);
                } else if (prompt !== "") {
                    // Window predates the remote socket: carry the prompt over
                    // on the clipboard and jump there
                    Quickshell.execDetached(["sh", "-c",
                        "printf %s " + JSON.stringify(prompt) + " | wl-copy; "
                        + "notify-send 'AI chat' 'No remote socket - prompt copied, paste it there'; "
                        + "hyprctl dispatch 'hl.dsp.focus({ window = \"address:" + entry.address + "\" })'"]);
                } else {
                    Quickshell.execDetached(["hyprctl", "dispatch",
                        "hl.dsp.focus({ window = \"address:" + entry.address + "\" })"]);
                }
            } else if (entry.kind === "resume") {
                launcher.resumeAi(entry.id, prompt);
            } else {
                launcher.askAi(prompt);
            }
            close();
            return;
        }
        if (launcher.mode === "clipboard") {
            Quickshell.execDetached(["sh", "-c",
                "cliphist decode " + entry.id + " | wl-copy"]);
        } else {
            // Through uwsm: the app gets its own systemd scope instead of
            // living (and dying) inside quickshell.service
            Quickshell.execDetached(["uwsm", "app", "--", entry.id + ".desktop"]);
        }
        close();
    }

    cascade: page

    ColumnLayout {
        id: page
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12
        HoverHandler { margin: 18; onHoveredChanged: if (!hovered && launcher.markedBy === "pointer") launcher.markedBy = "" }

        // ---- Search field ----
        Plate {
            Layout.fillWidth: true
            implicitHeight: Theme.liquid ? 92 : 52
            radius: Theme.pill
            // Milk: what is written stands on clear glass
            readonly property bool written: Theme.milk && input.text !== ""
            id: field
            color: written ? Theme.fill : Theme.veil(Theme.textDim, 0.10)
            Behavior on color { enabled: Theme.milk; ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12

            Text {
                text: launcher.mode === "clipboard" ? "󱉫"
                    : (launcher.aiActive ? "󰚩" : "󰍉")
                color: field.written ? Theme.onDye : launcher.aiActive ? Theme.accent : Theme.textDim
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font.pixelSize: Theme.liquid ? 40 : 22
                font.family: Theme.font
            }

            TextField {
                id: input
                Layout.fillWidth: true
                background: null
                placeholderText: launcher.mode === "clipboard"
                    ? "Search clipboard…"
                    : Settings.ai ? "Search apps or ask AI…" : "Search apps…"
                placeholderTextColor: Theme.textDim
                color: field.written ? Theme.onDye : Theme.text
                font.pixelSize: Theme.liquid ? 40 : 18
                font.family: Theme.font
                focus: true
                text: launcher.query
                onTextChanged: {
                    launcher.query = text;
                    launcher.markedBy = "keys";
                    list.currentIndex = 0;
                    grid.currentIndex = 0;
                    launcher.catIndex = 0;
                    aiView.currentIndex = 0;
                }

                // Escape is left to IslandPanel
                Keys.onPressed: ev => {
                    const n = filteredModel.values.length;
                    const arrow = [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(ev.key);
                    const sideways = ev.key === Qt.Key_Left || ev.key === Qt.Key_Right;
                    if (arrow && !launcher.aiActive && (!sideways || launcher.gridApps || launcher.catApps)) {
                        if (launcher.mark()) { ev.accepted = true; return; }
                        launcher.markedBy = "keys";
                    }
                    if (ev.key === Qt.Key_Tab) {
                        if (launcher.mode === "apps" && !launcher.aiActive)
                            launcher.nextView();
                        ev.accepted = true;
                    } else if (launcher.gridApps && ev.key === Qt.Key_Left) {
                        grid.currentIndex = Math.max(0, grid.currentIndex - 1);
                        ev.accepted = true;
                    } else if (launcher.gridApps && ev.key === Qt.Key_Right) {
                        grid.currentIndex = Math.min(n - 1, grid.currentIndex + 1);
                        ev.accepted = true;
                    } else if (launcher.catApps && ev.key === Qt.Key_Left) {
                        launcher.catIndex = Math.max(0, launcher.catIndex - 1);
                        ev.accepted = true;
                    } else if (launcher.catApps && ev.key === Qt.Key_Right) {
                        launcher.catIndex = Math.min(n - 1, launcher.catIndex + 1);
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_Down) {
                        if (launcher.aiActive)
                            aiView.moveDown();
                        else if (launcher.gridApps)
                            grid.currentIndex = Math.min(n - 1, grid.currentIndex + launcher.gridCols);
                        else if (launcher.catApps)
                            launcher.catIndex = Math.min(n - 1, launcher.catIndex + launcher.catCols);
                        else
                            list.incrementCurrentIndex();
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_Up) {
                        if (launcher.aiActive)
                            aiView.moveUp();
                        else if (launcher.gridApps)
                            grid.currentIndex = Math.max(0, grid.currentIndex - launcher.gridCols);
                        else if (launcher.catApps)
                            launcher.catIndex = Math.max(0, launcher.catIndex - launcher.catCols);
                        else
                            list.decrementCurrentIndex();
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                        ev.accepted = true;
                        // Nothing is marked: the best match of what was typed, or nothing
                        if (!launcher.aiActive && launcher.mark() && launcher.query.trim() === "") return;
                        const e = launcher.catApps ? launcher.catFlat[launcher.catIndex]
                            : launcher.aiActive ? aiView.currentEntry
                            : (launcher.gridApps ? grid.currentItem : list.currentItem)?.modelData;
                        if (e) launcher.activate(e);
                    }
                }
            }
        }
        }

        // ---- AI hint ----
        Text {
            visible: launcher.aiActive
            Layout.fillWidth: true
            text: "No app found  •  ↑↓ pick  •  Enter sends your message to the selection"
            color: Theme.textDim
            font.pixelSize: 14
            font.family: Theme.font
        }

        // ---- Results: list, AI view, icon grid or category grid ----
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: list
                anchors.fill: parent
                clip: true
                visible: there > 0
                property real there: launcher.gridApps || launcher.catApps || launcher.aiActive ? 0 : 1
                opacity: Theme.milk ? 1 : there
                layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
                layer.effect: CodeFade { strength: list.there; least: 0.5 }
                Behavior on there { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                currentIndex: 0
                model: filteredModel
                boundsBehavior: Flickable.StopAtBounds

                highlightFollowsCurrentItem: !Theme.milk
                highlight: Glide { at: list.currentItem; shown: launcher.marked; rail: Qt.rect(10, 9, 4, 32) }

                delegate: Item {
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 50

                    HoverField { selection: true; active: !Theme.milk && launcher.marked && index === list.currentIndex }
                    HoverHandler {
                        onHoveredChanged: if (hovered) { launcher.markedBy = "pointer"; list.currentIndex = index; }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 12

                        Rectangle {
                            opacity: Theme.clearType ? 0 : 1      // HoverField and Glide have one
                            width: 4
                            height: parent.height - 18
                            radius: 2
                            color: launcher.marked && index === list.currentIndex ? Theme.accent : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        }

                        // ---- App icon (icon-theme lookup) ----
                        Image {
                            visible: launcher.mode === "apps"
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            sourceSize.width: 64
                            sourceSize.height: 64
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            opacity: Theme.liquid ? Theme.objectA : 1
                            source: launcher.mode === "apps" && modelData.icon
                                ? Quickshell.iconPath(modelData.icon, "application-x-executable")
                                : ""
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: launcher.mode === "clipboard"
                                    ? (modelData.preview ?? "")
                                    : (modelData.name || "")
                                color: Theme.text
                                font.pixelSize: 16
                                font.family: Theme.font
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: launcher.mode === "apps" && text.length > 0
                                text: launcher.mode === "apps"
                                    ? (modelData.genericName || modelData.comment || "")
                                    : ""
                                color: Theme.textDim
                                font.pixelSize: 12
                                font.family: Theme.font
                                elide: Text.ElideRight
                            }
                        }
                    }

                    TapHandler {
                        onTapped: launcher.activate(modelData)
                    }
                }
            }

            // Clipboard: still reading, or really nothing in it
            Text {
                anchors.centerIn: parent
                visible: launcher.mode === "clipboard" && launcher.clipReady && filteredModel.values.length === 0
                text: launcher.query.trim() !== "" ? "No match" : "The clipboard history is empty"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 1 }
            }
            Column {
                visible: launcher.mode === "clipboard" && !launcher.clipReady
                x: 16
                y: 18
                spacing: 32
                Repeater {
                    model: [320, 460, 260]
                    Skeleton { required property int modelData; required property int index; width: modelData; step: index }
                }
            }

            LauncherAiView {
                id: aiView
                anchors.fill: parent
                visible: opacity > 0
                opacity: launcher.aiActive ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                active: launcher.aiActive
                entries: launcher.aiEntries
                preview: launcher.chatPreview
                loading: launcher.previewLoading
                onSelectionChanged: launcher.loadPreview()
                onActivated: entry => launcher.activate(entry)
            }

            GridView {
                id: grid
                anchors.fill: parent
                clip: contentHeight > height + 1
                visible: there > 0
                property real there: launcher.gridApps ? 1 : 0
                opacity: Theme.milk ? 1 : there
                layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
                layer.effect: CodeFade { strength: grid.there; least: 0.5 }
                Behavior on there { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                cellWidth: width / launcher.gridCols
                cellHeight: launcher.gridCellH
                currentIndex: 0
                model: filteredModel
                boundsBehavior: Flickable.StopAtBounds

                highlightFollowsCurrentItem: !Theme.milk
                highlight: Glide { at: grid.currentItem; shown: launcher.marked; inset: 5; radius: Theme.corner(16) }

                delegate: AppCell {
                    glides: true
                    required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    entry: modelData
                    current: launcher.marked && index === grid.currentIndex
                    onHoverEntered: { launcher.markedBy = "pointer"; grid.currentIndex = index; }
                    onActivated: launcher.activate(modelData)
                }
            }

            // ---- Grid by category: one section per group, same cells ----
            Flickable {
                id: cats
                anchors.fill: parent
                clip: true
                visible: there > 0
                property real there: launcher.catApps ? 1 : 0
                opacity: Theme.milk ? 1 : there
                layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
                layer.effect: CodeFade { strength: cats.there; least: 0.5 }
                Behavior on there { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                contentWidth: width
                contentHeight: catColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                function reveal(y, h) {
                    if (y < contentY) contentY = y;
                    else if (y + h > contentY + height) contentY = y + h - height;
                }
                onOpacityChanged: if (opacity === 1) contentY = 0

                Column {
                    id: catColumn
                    width: cats.width
                    spacing: 6

                    Repeater {
                        model: launcher.catSections
                        delegate: Column {
                            id: section
                            required property var modelData
                            width: catColumn.width

                            Item {
                                width: parent.width
                                height: launcher.catHeaderH
                                Eyebrow {
                                    anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 6 }
                                    text: section.modelData.title.toUpperCase()
                                    accent: true
                                    font.pixelSize: 12
                                    font.letterSpacing: 2.5
                                }
                            }

                            Grid {
                                width: parent.width
                                columns: launcher.catCols

                                Repeater {
                                    model: section.modelData.entries
                                    delegate: AppCell {
                                        id: cell
                                        required property var modelData
                                        width: cats.width / launcher.catCols
                                        height: launcher.gridCellH
                                        entry: modelData.e
                                        current: launcher.marked && launcher.catIndex === modelData.flat
                                        onCurrentChanged: if (current) {
                                            const p = cell.mapToItem(catColumn, 0, 0);
                                            cats.reveal(p.y, cell.height);
                                        }
                                        onHoverEntered: { launcher.markedBy = "pointer"; launcher.catIndex = modelData.flat; }
                                        onActivated: launcher.activate(modelData.e)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- Footer ----
        KeyHints {
            Layout.leftMargin: 6
            hints: [["↵", launcher.mode === "clipboard" ? "copy" : "launch"], ["↑↓", "navigate"]]
                .concat(launcher.mode === "apps" ? [["⇥", ({ list: "grid", grid: "categories", cats: "list" })[launcher.view]]] : [])
                .concat([["esc", "close"]])
        }
    }
}

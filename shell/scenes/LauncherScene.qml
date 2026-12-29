// =============================================================================
// Launcher scene: what is typed stands there as large as a headline, completed
// in thin glass by what Enter would start. Under it the apps lie loose on the
// desk. Where the pointer is (or the arrow keys are) there is a magnifier: what
// lies under it comes closer and pushes its neighbours aside, so nothing has to
// be marked. Tab: the field, by category, as a list. Nothing found: the AI.
// =============================================================================
import QtQuick
import Quickshell
import "../theme"
import "../liquid"
import "../modules"
import "../services"

Scene {
    id: s
    readonly property var d: panel
    readonly property real side: 0.075 * w
    readonly property var found: d.results.values
    readonly property bool clip: d.mode === "clipboard"
    readonly property bool wheel: !d.aiActive && !d.gridApps && !d.catApps
    readonly property var chosen: d.catApps ? d.catFlat[d.catIndex] : wheel ? list.currentItem?.modelData : field.now?.e
    function pick(e) { if (e) d.activate(e); }

    Flight {
        id: hero
        x: s.side - 10; y: 176
        width: 130; height: 130
        LogoMark { size: 130; color: Theme.text; raised: true }
    }
    Rise {
        x: s.side + 190; y: 170; width: s.w - 2 * s.side - 190; height: 144
        depth: 1.6
        Ask {
            id: ask
            anchors.fill: parent
            size: 112
            // What the pointer or the keys are on is named here, so the field needs no names
            hint: s.clip ? "Clipboard" : s.chosen && !s.d.aiActive ? "Open " + s.chosen.name : "Open"
            ghost: s.clip || s.d.aiActive ? "" : s.chosen?.name ?? ""
            text: s.d.query
            onEdited: t => { field.touched = t !== ""; s.d.setQuery(t); field.at = 0; s.d.catIndex = 0; list.currentIndex = 0; ai.currentIndex = 0; }
            Connections { target: s.d; function onQueryChanged() { if (ask.text !== s.d.query) ask.text = s.d.query; } }
            onKeyed: ev => {
                const n = s.found.length, cat = s.d.catApps;
                const by = ev.key === Qt.Key_Left ? -1 : ev.key === Qt.Key_Right ? 1 : 0;
                const down = ev.key === Qt.Key_Down ? 1 : ev.key === Qt.Key_Up ? -1 : 0;
                if (ev.key === Qt.Key_Tab) { if (!s.clip && !s.d.aiActive) s.d.nextView(); }
                else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) s.pick(s.d.aiActive ? ai.currentEntry : s.chosen);
                else if (by && !s.wheel && !s.d.aiActive) {
                    if (cat) s.d.catIndex = Math.max(0, Math.min(n - 1, s.d.catIndex + by)); else field.go(field.at + by);
                } else if (down) {
                    if (s.d.aiActive) { if (down > 0) ai.moveDown(); else ai.moveUp(); }
                    else if (s.wheel) { if (down > 0) list.incrementCurrentIndex(); else list.decrementCurrentIndex(); }
                    else if (cat) s.d.catIndex = groups.step(down);
                    else field.go(field.at + down * field.cols);
                } else return;
                ev.accepted = true;
            }
        }
    }

    // An app: its icon poured from glass, and its name
    component App: Item {
        id: app
        property var entry: null
        property bool here: false
        property bool named: true
        property real size: 124
        Image {
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: app.named ? -24 : 0 }
            width: app.size; height: app.size
            sourceSize: Qt.size(320, 320)
            fillMode: Image.PreserveAspectFit
            asynchronous: true; mipmap: true
            opacity: Theme.objectA
            source: app.entry?.icon ? Quickshell.iconPath(app.entry.icon, "application-x-executable") : ""
        }
        Word {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
            visible: app.named
            width: Math.min(implicitWidth, parent.width - 44)
            text: app.entry?.name ?? ""
            size: 24
            dim: !app.here
        }
    }

    // ---- The field ----
    Rise {
        present: s.d.gridApps
        wait: 0
        x: s.side - 60; y: 380; width: s.w - 2 * s.side + 120; height: s.h - 380
        depth: 0.8
        Flickable {
            id: field
            readonly property int cols: Math.max(4, Math.floor(width / 316))
            readonly property real cw: width / cols
            readonly property real ch: 296
            property bool touched: false
            property int at: 0
            readonly property var now: { const e = s.found[Math.min(at, s.found.length - 1)]; return e ? { e: e } : null; }
            function go(i) {
                touched = true;
                at = Math.max(0, Math.min(s.found.length - 1, i));
                lensX = (at % cols + 0.5) * cw; lensY = (Math.floor(at / cols) + 0.5) * ch + topMargin;
                const y = Math.floor(at / cols) * ch;
                if (y < contentY) turn.to = y; else if (y + ch > contentY + height - 150) turn.to = Math.min(contentHeight - height + bottomMargin, y + ch - height + 150); else return;
                turn.restart();
            }
            Spring { id: turn; target: field; property: "contentY"; kind: "glide" }

            // The magnifier follows softly
            property real lensX: 0.5 * cw
            property real lensY: 0.5 * ch
            property real mx: lensX
            property real my: lensY
            Behavior on mx { SmoothedAnimation { velocity: -1; duration: 210 } }
            Behavior on my { SmoothedAnimation { velocity: -1; duration: 210 } }

            anchors.fill: parent
            contentWidth: width
            contentHeight: Math.ceil(s.found.length / cols) * ch
            bottomMargin: 150
            boundsBehavior: Flickable.DragOverBounds
            Repeater {
                model: s.d.results
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property real homeX: (index % field.cols) * field.cw
                    readonly property real homeY: Math.floor(index / field.cols) * field.ch
                    readonly property real place: homeY - field.contentY + height / 2
                    // On the way to its place when others leave
                    property real gx: homeX
                    property real gy: homeY
                    property bool ready: false
                    Component.onCompleted: { if (s.settled) lit = 1; else dawn.start(); Qt.callLater(() => ready = true); }
                    Behavior on gx { enabled: cell.ready && s.settled; Spring { kind: "glide" } }
                    Behavior on gy { enabled: cell.ready && s.settled; Spring { kind: "glide" } }
                    // Opening: the light goes over the field from the logo, and each rises as it arrives
                    property real lit: 0
                    property real up: 0
                    SequentialAnimation {
                        id: dawn
                        PauseAnimation { duration: 150 + Math.min(250, Math.hypot(cell.index % field.cols, 1.2 * Math.floor(cell.index / field.cols)) * 26) }
                        ParallelAnimation {
                            NumberAnimation { target: cell; property: "lit"; to: 1; duration: 100; easing.type: Easing.OutQuad }
                            Spring { target: cell; property: "up"; to: 1; kind: "glide" }
                        }
                    }
                    onLitChanged: if (lit === 1 && !dawn.running) up = 1
                    readonly property real fx: homeX + width / 2 - field.mx
                    readonly property real fy: homeY + height / 2 - field.my
                    readonly property real far: Math.hypot(fx, fy) / 280
                    readonly property real close: far > 3 ? 0 : Math.exp(-far * far)
                    readonly property real push: far > 4 ? 0 : (field.touched ? 58 : 34) * Math.exp(-0.42 * far * far)
                    x: gx + push * fx / 280
                    y: gy + push * fy / 280 + 50 * (1 - up)
                    width: field.cw; height: field.ch
                    scale: (0.55 + 0.45 * up) * (1 + (field.touched ? 0.46 : 0.34) * close)
                    Behavior on scale { enabled: !field.touched && s.settled; Spring { kind: "touch" } }
                    z: close
                    opacity: lit * Math.max(0, Math.min(1, (place + 60) / 130, (field.height - place - 20) / 200))
                    visible: opacity > 0.01
                    App { anchors.fill: parent; entry: cell.modelData; size: 184; named: false }
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function cellAt(x, y) {
                    const c = Math.floor(x / field.cw), i = Math.floor(y / field.ch) * field.cols + c;
                    return c >= 0 && c < field.cols && i >= 0 && i < s.found.length ? i : -1;
                }
                onPositionChanged: ev => {
                    field.touched = true;
                    field.lensX = ev.x; field.lensY = ev.y;
                    const i = cellAt(ev.x, ev.y);
                    if (i >= 0) field.at = i;
                }
                onClicked: ev => { const i = cellAt(ev.x, ev.y); if (i >= 0) s.pick(s.found[i]); else s.d.close(); }
            }
        }
    }

    // ---- By category: its name, and beside it what belongs to it ----
    Rise {
        present: s.d.catApps
        x: s.side; y: 380; width: s.w - 2 * s.side; height: s.h - 380
        depth: 0.8
        Flickable {
            id: groups
            readonly property real lead: 460
            readonly property int cols: Math.max(3, Math.floor((width - lead) / 236))
            function step(by) {
                const secs = s.d.catSections, i = s.d.catIndex;
                const a = secs.findIndex(x => x.entries.some(e => e.flat === i));
                if (a < 0) return 0;
                const k = i - secs[a].entries[0].flat, to = k + by * cols;
                if (to >= 0 && to < secs[a].entries.length) return i + by * cols;
                const next = secs[a + by];
                if (!next) return i;
                const col = k % cols, rows = Math.ceil(next.entries.length / cols);
                return next.entries[Math.min(next.entries.length - 1, by > 0 ? col : (rows - 1) * cols + col)].flat;
            }
            anchors.fill: parent
            contentWidth: width
            contentHeight: rowsCol.height
            bottomMargin: 220
            boundsBehavior: Flickable.DragOverBounds
            Spring { id: roll; target: groups; property: "contentY"; kind: "glide" }
            Column {
                id: rowsCol
                width: parent.width
                spacing: 56
                Repeater {
                    model: s.d.catSections
                    Item {
                        id: sec
                        required property var modelData
                        width: rowsCol.width; height: Math.ceil(modelData.entries.length / groups.cols) * 236
                        Word { y: 58; text: sec.modelData.title; size: 52; dim: !sec.modelData.entries.some(e => e.flat === s.d.catIndex) }
                        Repeater {
                            model: sec.modelData.entries
                            App {
                                id: mate
                                required property var modelData
                                required property int index
                                readonly property real place: sec.y + y - groups.contentY + height / 2
                                x: groups.lead + (index % groups.cols) * width; y: Math.floor(index / groups.cols) * 236
                                width: (groups.width - groups.lead) / groups.cols; height: 236
                                entry: modelData.e
                                here: s.d.catIndex === modelData.flat
                                scale: here ? 1.24 : 0.92
                                Behavior on scale { Spring { kind: "touch" } }
                                opacity: Math.max(0, Math.min(1, (place + 60) / 130, (groups.height - place - 20) / 200))
                                onHereChanged: if (here && !tap.containsMouse) {
                                    const y0 = sec.y + y;
                                    if (y0 < groups.contentY) roll.to = y0; else if (y0 + 400 > groups.contentY + groups.height) roll.to = y0 + 400 - groups.height; else return;
                                    roll.restart();
                                }
                                MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: s.d.catIndex = mate.modelData.flat; onClicked: s.pick(mate.modelData.e) }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- As a list, and the clipboard ----
    Rise {
        present: s.wheel
        x: s.side + 190; y: 340; width: s.w - 2 * s.side - 190; height: s.h - 340
        depth: 0.9
        Wheel {
            id: list
            anchors.fill: parent
            size: s.clip ? 60 : 72
            model: s.wheel ? s.d.results : null
            title: m => s.clip ? (m.preview ?? "").replace(/\s+/g, " ").slice(0, 160) : m.name || ""
            sub: m => s.clip ? "" : m.genericName || m.comment || ""
            icon: s.clip ? null : m => m.icon ? Quickshell.iconPath(m.icon, "application-x-executable") : ""
            onPicked: e => s.pick(e)
        }
        Word {
            y: 200
            visible: s.clip && s.d.clipReady && s.found.length === 0
            text: s.d.query.trim() !== "" ? "Nothing like that" : "Nothing copied yet"
            size: 60; dim: true
        }
    }

    // ---- The AI ----
    Rise {
        present: s.d.aiActive
        x: s.side; y: 400; width: s.w - 2 * s.side; height: s.h - 520
        // The chats on the left, what was said in the chosen one on the right,
        // from its end upwards
        Wheel {
            id: ai
            readonly property var currentEntry: currentItem?.modelData ?? null
            function moveUp() { decrementCurrentIndex(); }
            function moveDown() { incrementCurrentIndex(); }
            width: 0.42 * parent.width; height: parent.height
            size: 52; pitch: 104
            model: s.d.aiActive ? s.d.aiEntries : []
            title: m => m.title
            tone: m => m.kind === "resume" ? Theme.text : Theme.accent
            onCurrentIndexChanged: s.d.loadPreview()
            onModelChanged: s.d.loadPreview()
            onPicked: e => s.pick(e)
            Component.onCompleted: s.d.stageAi = ai
            Component.onDestruction: if (s.d) s.d.stageAi = null
        }
        Item {
            id: talk
            x: 0.47 * parent.width; width: parent.width - x; height: parent.height
            Word { width: parent.width; text: ai.currentEntry?.sub || (ai.currentEntry?.kind === "new" ? "Enter starts it with what you wrote" : "Enter sends it there"); size: 34; dim: true }
            Flickable {
                id: said
                anchors { fill: parent; topMargin: 90 }
                contentHeight: words.implicitHeight
                bottomMargin: 60
                clip: true
                boundsBehavior: Flickable.DragOverBounds
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height + bottomMargin)
                opacity: s.d.previewLoading ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Column {
                    id: words
                    width: Math.min(said.width, 1300)
                    spacing: 52
                    Repeater {
                        // "**You**", "**AI**" on a line of its own (ai-transcript.sh)
                        model: s.d.chatPreview.split(/^\*\*(You|AI)\*\*\s*$/m).slice(1).reduce((all, x, i) => { if (i % 2 === 0) all.push([x, ""]); else all[all.length - 1][1] = x.trim(); return all; }, [])
                        Column {
                            required property var modelData
                            width: words.width
                            spacing: 12
                            Word { text: parent.modelData[0] === "You" ? "You asked" : "The answer"; size: 28; dim: true }
                            Word { width: parent.width; text: parent.modelData[1]; textFormat: Text.MarkdownText; elide: Text.ElideNone; wrapMode: Text.Wrap; size: parent.modelData[0] === "You" ? 46 : 32; lineHeight: 1.25 }
                        }
                    }
                }
            }
        }
    }
}

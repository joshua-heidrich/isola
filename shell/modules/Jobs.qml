// Work going on in the background that this shell did not start itself (or
// that has no display of its own): scans, searches and builds report to one
// file, see scripts/jobs.py. Shown by the health pill and the System sheet.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: jobs

    // [{ kind: audit | search | build, title, item, done, total, started }]
    readonly property var list: Object.values(known)
        .filter(j => now - j.beat < 30).sort((a, b) => a.started - b.started)
    readonly property bool busy: list.length > 0
    function has(kind) { return list.some(j => j.kind === kind); }
    // 0..1, or -1 when none of them knows how far it is
    readonly property real progress: {
        const j = list.find(j => j.total > 0);
        return j ? j.done / j.total : -1;
    }
    signal finished(string kind)

    property var known: ({})
    property real now: Date.now() / 1000
    property var before: []
    onListChanged: {
        const kinds = list.map(j => j.kind);
        for (const k of before) if (!kinds.includes(k)) finished(k);
        before = kinds;
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/quickshell/jobs.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            jobs.now = Date.now() / 1000;
            try { jobs.known = JSON.parse(text()); } catch (e) { jobs.known = {}; }
        }
    }
    // Drops the ones that stopped reporting; also finds the file when it is
    // written for the first time
    Timer {
        interval: jobs.busy ? 5000 : 20000
        running: true
        repeat: true
        onTriggered: { jobs.now = Date.now() / 1000; file.reload(); }
    }
}

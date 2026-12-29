// =============================================================================
// The stage: a window over everything in which a look can act (`stage` in its
// Look.qml, a stage/Scene.qml): windows get built, blown up or fetched. It
// takes no input and only exists while something plays. Hyprland's events are
// the cue; nothing plays behind a fullscreen window. Quick Settings >
// Appearance > Effects turns it off (toggle-effects.sh -> Theme.effects).
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"

Scope {
    id: stage

    property var bar: null               // Bar.qml: where the pills are
    property var updater: null           // SoftwareUpdate
    property var notifStore: null
    readonly property var scene: win.item?.scene ?? null
    readonly property bool on: Theme.effects && !!Looks.current?.stage

    // ---- What Hyprland says ----
    property var rects: ({})             // address: where the window was last
    property var waiting: []             // opened, but not measured yet
    property int last: 0                 // the workspace before
    property bool ready: false
    Timer { interval: 4000; running: true; onTriggered: stage.ready = true }
    readonly property var screen: Quickshell.screens[0] ?? null
    readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
    // Fullscreen, not merely maximized: Hyprland's workspace does not tell them apart
    readonly property bool covered: (monitor?.activeWorkspace?.hasFullscreen ?? false) && Object.values(rects).some(r => r.full && r.ws === Spaces.active)
    function measure(t) {
        const o = t?.lastIpcObject, m = monitor;
        if (!o?.at || !o.size || !m || o.monitor !== m.id) return null;
        return { rect: Qt.rect(o.at[0] - m.x, o.at[1] - m.y, o.size[0], o.size[1]), ws: o.workspace?.id ?? 0, app: o.class ?? "", full: o.fullscreen >= 2 };
    }
    function remember() { const all = {}; for (const t of Hyprland.toplevels.values) { const r = measure(t); if (r) all[t.address] = r; } rects = all; }
    function fits(r) { return r && ready && !covered && r.ws === Spaces.active && r.rect.width > 240 && r.rect.height > 140; }
    Timer { id: look; interval: 350; onTriggered: { Hyprland.refreshToplevels(); keep.restart(); } }
    Timer { id: keep; interval: 60; onTriggered: stage.remember() }
    Timer { id: find; interval: 8; repeat: true; property int left: 0
        onTriggered: {
            // Hyprland announces a window before it lists it: ask until it does
            Hyprland.refreshToplevels();
            const open = [];
            for (const a of stage.waiting) {
                const r = stage.measure(Hyprland.toplevels.values.find(t => t.address === a));
                if (!r) { open.push(a); continue; }
                stage.rects[a] = r;
                if (stage.fits(r)) stage.scene?.opened(r.rect, r.app);
            }
            stage.waiting = open;
            if (open.length === 0 || --left <= 0) { stage.waiting = []; stop(); }
        } }
    Connections {
        target: Hyprland
        enabled: stage.on
        function onRawEvent(ev) {
            const a = ev.data.split(",")[0];
            if (ev.name === "openwindow") {
                stage.waiting = [...stage.waiting, a]; find.left = 90;
                find.restart(); look.restart();
            } else if (ev.name === "closewindow") {
                const r = stage.rects[a];
                if (stage.fits(r)) stage.scene?.closed(r.rect);
                delete stage.rects[a]; look.restart();
            } else if (ev.name === "workspacev2") {
                const id = parseInt(a);
                if (stage.ready && stage.last && id !== stage.last && !stage.covered) stage.scene?.switched(id > stage.last ? 1 : -1);
                stage.last = id; look.restart();
            } else if (["activewindowv2", "movewindowv2", "changefloatingmode", "fullscreen"].includes(ev.name)) look.restart();
        }
    }
    onOnChanged: if (on) { last = Spaces.active; look.restart(); }

    // ---- What the shell says ----
    Connections { target: stage.notifStore; ignoreUnknownSignals: true; enabled: stage.on
        function onArrived() { if (stage.ready && !stage.covered && !(stage.notifStore.dnd ?? false)) stage.scene?.noticed(); } }
    property string mode: updater?.mode ?? ""
    property string before: ""
    onModeChanged: { if (on && before === "running" && (mode === "restart" || mode === "current")) scene?.finished(); before = mode; }
    // Every few minutes somebody passes by
    Timer { interval: 170000 + 60000 * Math.random(); running: stage.on; repeat: true; onTriggered: if (!stage.covered) stage.scene?.passed() }

    FileView { id: wall; path: stage.on ? Theme.stateDir + "/wallpaper" : ""; watchChanges: true; onFileChanged: reload(); printErrors: false }

    LazyLoader {
        id: win
        active: stage.on && stage.screen !== null
        PanelWindow {
            property alias scene: hold.item
            screen: stage.screen
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: (hold.item?.playing ?? 0) > 0
            WlrLayershell.namespace: "isola-stage"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            Loader {
                id: hold
                width: stage.screen?.width ?? 0; height: stage.screen?.height ?? 0
                sourceComponent: Looks.current?.stage ?? null
                onLoaded: { item.place = (p, q) => stage.bar?.pillRect(p, q); item.wallpaper = Qt.binding(() => wall.text().trim() ? "file://" + wall.text().trim() : ""); }
            }
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// =============================================================================
// Workspaces for the bar: which one is focused, which exist, and the ones that
// belong to an app (the AI panel on 11, then sukashi.apps).
// =============================================================================
Singleton {
    id: root

    // The focused workspace, straight from Hyprland's event stream.
    // Hyprland.focusedWorkspace only updates after Quickshell re-queries
    // the monitors (~200ms late), which left the bar trailing behind the
    // workspace slide. The property still corrects anything the events miss.
    property int active: Hyprland.focusedWorkspace?.id ?? 0
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "workspacev2" || ev.name === "focusedmonv2") {
                const id = parseInt(ev.data.split(",")[ev.name === "workspacev2" ? 0 : 1]);
                if (!isNaN(id)) root.active = id;
            }
        }
        function onFocusedWorkspaceChanged() {
            if (Hyprland.focusedWorkspace) root.active = Hyprland.focusedWorkspace.id;
        }
    }
    function exists(id) { return Hyprland.workspaces.values.some(ws => ws.id === id); }

    readonly property var apps: (Settings.ai ? [{ key: "ai", ws: 11, icon: "󰚩", run: ["ai-panel.sh"] }] : [])
        .concat(Settings.apps.map(a => ({ key: a.key, ws: a.workspace, icon: a.icon, run: ["app-workspace.sh", a.key] })))
}

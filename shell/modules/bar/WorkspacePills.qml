// =============================================================================
// Workspace pills at the bar's left: one pill for the regular workspaces
// 1-9 (active one filled), one for the app workspaces from 11 on (the AI
// panel, then sukashi.apps) whose segments launch or focus their app. The active workspace is an accent capsule that glides between
// the segments (GroupPill `glide`). Each pill fades away when none of its
// workspaces exist.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../theme"
import "../../services"
import ".."

Row {
    id: pills
    spacing: 8
    readonly property rect selection: wsPill.selected ? wsPill.selection : appPill.selection

    readonly property int activeId: Spaces.active

    // ---- Workspaces: one large pill, active workspace filled ----
    GroupPill {
        id: wsPill
        present: Hyprland.workspaces.values.some(ws => ws.id >= 1 && ws.id <= 10)
        glide: true
        selected: {
            const id = pills.activeId;
            return wsRep.count > 0 && id >= 1 && id <= 9 ? wsRep.itemAt(id - 1) : null;
        }

        Repeater {
            id: wsRep
            model: 9

            Seg {
                id: wsSeg
                required property int index
                readonly property bool isActive: pills.activeId === index + 1
                readonly property var workspace:
                    Hyprland.workspaces.values.find(ws => ws.id === index + 1) ?? null

                visible: isActive || workspace !== null
                text: "" + (index + 1)
                // The label inverts where the capsule covers it
                fg: wsPill.ink(workspace !== null ? Theme.accent : Theme.textDim, Theme.accentFg, wsPill.coverage(wsSeg))
                fgAnimated: false
                segBg: isActive ? Theme.accent : "transparent"
                paintFill: false
                // Lua config: dispatch takes a Lua dispatcher expression
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (index + 1) + " })")
            }
        }
    }

    // ---- App workspaces in their own pill ----
    GroupPill {
        id: appPill
        present: Hyprland.workspaces.values.some(ws => appRep.model.some(m => m.ws === ws.id))
        glide: true
        selected: {
            const id = pills.activeId;
            const i = appRep.count > 0 ? appRep.model.findIndex(m => m.ws === id) : -1;
            return i >= 0 ? appRep.itemAt(i) : null;
        }

        Repeater {
            id: appRep
            model: Spaces.apps

            Seg {
                id: appSeg
                required property var modelData
                readonly property bool isActive: pills.activeId === modelData.ws
                readonly property var workspace:
                    Hyprland.workspaces.values.find(ws => ws.id === modelData.ws) ?? null

                visible: isActive || workspace !== null
                text: modelData.icon
                fg: appPill.ink(Theme.accent, Theme.accentFg, appPill.coverage(appSeg))
                fgAnimated: false
                segBg: isActive ? Theme.accent : "transparent"
                paintFill: false
                onClicked: Quickshell.execDetached([Theme.scripts + "/" + modelData.run[0], ...modelData.run.slice(1)])
            }
        }
    }
}

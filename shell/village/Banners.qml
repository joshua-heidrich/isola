// The workspaces: numbers, then the ones that belong to an app.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../tiles"
Item {
    implicitWidth: row.width
    implicitHeight: 52
    width: row.width
    height: 52
    // An app's own color, where everybody knows it
    readonly property var hues: ({ discord: "#7c8bff", spotify: "#3ddc74", whatsapp: "#3ddc84", steam: "#6aa9e8", telegram: "#4db4f0", signal: "#6a9bff", github: "#a9b4c8", obsidian: "#a78bfa" })
    Loader { width: row.width; height: 52; sourceComponent: Theme.skin.beam ?? null }
    Row {
        id: row
        Repeater {
            model: 9
            Fold {
                id: f
                required property int index
                on: Spaces.active === index + 1 || Spaces.exists(index + 1)
                width: (natural + gap) * k
                Banner { number: f.index + 1; active: Spaces.active === number; sat: active ? 1 : 0.7
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })") }
            }
        }
        Item { width: apps.count > 0 ? 9 : 0; height: 1 }
        Repeater {
            id: apps
            model: Spaces.apps
            Fold {
                id: g
                required property var modelData
                on: Spaces.active === modelData.ws || Spaces.exists(modelData.ws)
                width: (natural + gap) * k
                Banner { ai: g.modelData.key === "ai"; icon: ai ? "" : g.modelData.icon; active: Spaces.active === g.modelData.ws
                    hue: hues[g.modelData.key] ?? Theme.palette.accent; sat: active ? 1 : 0.8
                    onClicked: Quickshell.execDetached([Theme.scripts + "/" + g.modelData.run[0], ...g.modelData.run.slice(1)]) }
            }
        }
    }
}

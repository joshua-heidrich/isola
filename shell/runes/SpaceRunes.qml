// The workspaces. The one in use burns brightest, and a flare lies under it
// that glides along when it changes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../tiles"
import "Runes.js" as Runes
Item {
    id: spaces
    implicitWidth: row.width
    implicitHeight: Theme.barHeight
    width: row.width
    height: Theme.barHeight
    readonly property var names: ({ chrome: "browser", firefox: "browser", web: "browser", music: "note" })
    component Place: Fold {
        id: place
        property int ws
        property alias sign: s
        default property alias scene: s.scene
        signal go()
        readonly property bool active: Spaces.active === ws
        on: active || Spaces.exists(ws)
        gap: 0; tall: Theme.barHeight
        width: natural * k
        Sign { id: s; width: 48; rest: place.active ? 1 : 0.72; sat: place.active ? 1 : 0.6; onClicked: place.go()
            Behavior on rest { NumberAnimation { duration: 300 } } }
        onActiveChanged: if (active) s.kindle()
    }
    Row {
        id: row
        Repeater { id: plain; model: 9
            Place { id: p; required property int index; ws: index + 1
                onGo: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })")
                RuneText { y: -1; text: p.ws; size: 22; color: p.sign.stroke; opacity: p.sign.strength } } }
        Item { width: 14; height: 1; visible: apps.count > 0 }
        Repeater { id: apps; model: Spaces.apps
            Place { id: a; required property var modelData; ws: modelData.ws; sign.width: 54
                readonly property string rune: names[modelData.key] ?? modelData.key
                onGo: Quickshell.execDetached([Theme.scripts + "/" + modelData.run[0], ...modelData.run.slice(1)])
                Rune { y: -1; name: Runes.signs[a.rune] ? a.rune : ""; size: 0.78; color: a.sign.stroke; light: a.sign.light; strength: a.sign.strength; run: a.sign.run; fade: 0.7 }
                Text { visible: !Runes.signs[a.rune]; x: -width / 2; y: -height / 2 - 1; text: a.modelData.icon; color: a.sign.stroke; opacity: a.sign.strength; font { family: Theme.font; pixelSize: 28 } } } }
    }
    Item {
        id: flare
        readonly property Item target: {
            const id = Spaces.active;
            for (let i = 0; i < plain.count; i++) if (plain.itemAt(i)?.ws === id) return plain.itemAt(i);
            for (let i = 0; i < apps.count; i++) if (apps.itemAt(i)?.ws === id) return apps.itemAt(i);
            return null;
        }
        x: target ? target.x + target.width / 2 : 0
        Behavior on x { Spring { kind: "snappy" } }
        y: 64
        opacity: target ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Rune { name: "flare"; color: Theme.lightBase ? Theme.accent : Qt.tint(Theme.accent, "#60ffffff"); fade: 1 }
    }
}

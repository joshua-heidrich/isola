// The workspaces. Here the number itself is the glyph: large and faint, the one
// in use at full strength, with a light under it that glides along.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../tiles"
import "../tiles/Tones.js" as Tones
Item {
    id: spaces
    implicitWidth: row.width
    implicitHeight: Theme.barHeight
    width: row.width
    height: Theme.barHeight
    component Place: Fold {
        id: place
        property int ws
        property alias sign: s
        default property alias scene: s.scene
        signal go()
        readonly property bool active: Spaces.active === ws
        property real lit: active ? 1 : 0
        Behavior on lit { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        readonly property color tone: Qt.rgba(s.tone.r + (s.ink.r - s.tone.r) * lit, s.tone.g + (s.ink.g - s.tone.g) * lit, s.tone.b + (s.ink.b - s.tone.b) * lit, 1)
        readonly property real shown: 0.42 + 0.58 * Math.max(lit, 0.6 * s.live)
        on: active || Spaces.exists(ws)
        gap: 0; tall: Theme.barHeight
        width: natural * k
        Sign { id: s; width: 40 + 12 * place.lit; sat: 0.8; onClicked: place.go() }
        onActiveChanged: if (active) s.kindle()
    }
    Row {
        id: row
        Repeater { id: plain; model: 9
            Place { id: p; required property int index; ws: index + 1
                onGo: Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })")
                Figure { y: 0; text: p.ws; size: 38; color: p.tone; opacity: p.shown; scale: 0.86 + 0.14 * p.lit } } }
        Item { width: 16; height: 1; visible: apps.count > 0 }
        Repeater { id: apps; model: Spaces.apps
            Place { id: a; required property var modelData; ws: modelData.ws
                onGo: Quickshell.execDetached([Theme.scripts + "/" + modelData.run[0], ...modelData.run.slice(1)])
                Text { x: -width / 2; y: -height / 2; text: a.modelData.icon; color: a.tone; opacity: a.shown; scale: 0.88 + 0.12 * a.lit; font { family: "JetBrainsMono Nerd Font"; pixelSize: 36 } } } }
    }
    Item {
        id: under
        readonly property Item target: {
            const id = Spaces.active;
            for (let i = 0; i < plain.count; i++) if (plain.itemAt(i)?.ws === id) return plain.itemAt(i);
            for (let i = 0; i < apps.count; i++) if (apps.itemAt(i)?.ws === id) return apps.itemAt(i);
            return null;
        }
        // Both ends run on their own spring: on the way it stretches
        property real a: target ? target.x + target.width / 2 : 0
        property real b: a
        Behavior on a { Spring { kind: "snappy" } }
        Behavior on b { Spring { kind: "smooth" } }
        opacity: target ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Rectangle { x: Math.min(under.a, under.b) - 11; width: Math.abs(under.a - under.b) + 22; y: 63; height: 4; radius: 2; color: Theme.lightBase ? Theme.accent : Qt.tint(Theme.accent, "#30ffffff") }
        Glow { x: under.a; y: 65; r: 34; color: Theme.accent; core: Theme.lightBase ? 0.16 : 0.30 }
    }
}

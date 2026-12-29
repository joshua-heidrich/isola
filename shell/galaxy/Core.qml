// Stay awake: the fusion core runs. Off, it cools down to embers.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property bool on: false
    width: 58; skyTop: "#0b1220"; skyBottom: "#16202e"
    property real heat: on ? 1 : 0
    Behavior on heat { NumberAnimation { duration: 800; easing.type: Easing.OutCubic } }
    Spin { id: spin; speed: tile.hovered ? 120 : 0; inertia: 0.9 }
    Layer { depth: 0
        Glow { x: 29; y: 26; r: 30; color: "#7fd8ff"; core: 0.12 + 0.75 * tile.heat }
        Vec { visible: true; d: "M4 22H54V30H4Z"; a: M.hull.mid; b: M.hull.deep; y0: 22; y1: 30 } }
    Layer { depth: 0.5
        Rectangle { x: 10; y: 7; width: 38; height: 38; radius: 19; color: "#0a111a"; antialiasing: true; border { width: 3; color: M.hull.mid } }
        Item { x: 29; y: 26; rotation: spin.angle
            Repeater { model: 6; Item { required property int index; rotation: index * 60; Vec { d: "M-5 -17.6A18.3 18.3 0 0 1 5 -17.6L4 -13.4A14 14 0 0 0 -4 -13.4Z"; a: M.hull.hi; b: M.hull.lit; y0: -18; y1: -13 } Rectangle { x: -1; y: -16.6; width: 2; height: 2; radius: 1; color: M.mix("#ff9a4a", "#bff0ff", tile.heat) } } } }
        Item { x: 29; y: 26; rotation: -1.6 * spin.angle; scale: 0.55 + 0.45 * tile.heat
            Glow { r: 15; color: M.mix("#ff7a3a", "#8fe4ff", tile.heat); core: 0.55 + 0.4 * tile.heat }
            Vec { d: "M0 -11C2 -4 4 -2 11 0C4 2 2 4 0 11C-2 4 -4 2 -11 0C-4 -2 -2 -4 0 -11Z"; a: M.mix("#ffb27a", "#ffffff", tile.heat); b: M.mix("#c2502a", "#a8ecff", tile.heat); y0: -11; y1: 11 } } }
}

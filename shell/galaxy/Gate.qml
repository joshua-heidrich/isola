// The way to the internet: a jump gate, open while there is a link.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property string kind: "ethernet"
    readonly property bool lit: kind !== "none"
    width: 60; skyTop: "#0a1220"; skyBottom: "#15253a"
    Spin { id: spin; speed: tile.hovered && tile.lit ? 90 : 0; inertia: 0.8 }
    Layer { depth: -0.8; Stars { anchors.fill: parent; count: 12 } }
    Layer { depth: 0.3; visible: tile.lit
        Glow { x: 30; y: 26; r: 32; color: M.beam.lit; core: 0.7 }
        Rectangle { x: 14; y: 10; width: 32; height: 32; radius: 16; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#d8f4ff" } GradientStop { position: 0.5; color: "#3f95d8" } GradientStop { position: 1; color: "#143a66" } } }
        Item { x: 30; y: 26; rotation: spin.angle
            Repeater { model: 6; Item { required property int index; rotation: index * 60
                Vec { d: "M1.5 0C3 -6 9.5 -9 14.6 -5.4C10 -6.6 5.4 -4.6 3.4 0.4Z"; a: index % 2 ? "#ffffff" : "#bfe8ff"; b: "#00ffffff"; y0: -9; y1: 1; opacity: index % 2 ? 0.85 : 0.5 } } } }
        Glow { x: 30; y: 26; r: 8; color: "white"; core: 0.9 } }
    Layer { depth: 0.6
        Rectangle { x: 10; y: 6; width: 40; height: 40; radius: 20; antialiasing: true; color: "transparent"; border { width: 5; color: M.hull.mid } }
        Rectangle { x: 10; y: 6; width: 40; height: 40; radius: 20; antialiasing: true; color: "transparent"; border { width: 1.2; color: M.hull.hi } }
        Item { x: 30; y: 26; rotation: -0.4 * spin.angle; Repeater { model: 8; Item { required property int index; rotation: index * 45 + 22.5
            Vec { d: "M-4 -21.6H4L3 -14.6H-3Z"; a: M.hull.hi; b: M.hull.lo; y0: -22; y1: -14 } Rectangle { x: -1.2; y: -19; width: 2.4; height: 2.4; radius: 1.2; color: tile.lit ? "#bff0ff" : "#3a4654" } } } } }
    Layer { depth: 0.9; visible: tile.kind === "wifi"; Vec { d: "M24.6 31a7.6 7.6 0 0 1 10.8 0M20.4 26.2a13.6 13.6 0 0 1 19.2 0"; line: "white"; w: 2.6 } Rectangle { x: 28; y: 33; width: 4; height: 4; radius: 2; color: "white" } }
}

// The ground of an island or a sheet: a table framed in wood and gold. In the
// dark it is a board of walnut, in the light a sheet of parchment. In the corner
// lies what the island is about, under it the rose of a map.
import QtQuick
import Quickshell
import "../theme"
import "../tiles"
import "../services"
import "Mat.js" as M
Item {
    id: keep
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius: 12
    readonly property bool light: Theme.lightBase
    SystemClock { id: clock; precision: SystemClock.Minutes }
    TilePanel {
        id: ground
        anchors.fill: parent
        sign: keep.sign; open: keep.open; sheet: keep.sheet; full: keep.full; radius: keep.radius
        high: keep.light ? "#fbf1d6" : "#3b2616"; low: keep.light ? "#ecd7a6" : "#1c100a"
        strength: ({ calendar: keep.light ? 0.5 : 0.28, activity: 0.2, net: 0.36, power: 0.36, system: 0.34, shortcuts: 0.34, speed: 0.4, weather: 0.6 })[sign] ?? (keep.light ? 0.55 : 0.5)
        own: ({ launcher: castle, calendar: page, passwords: chest, net: beacon, speed: beacon, bt: norse, settings: mill, power: fire, activity: field, media: coin })
    }
    Component { id: castle; Castle { bare: true; clickable: false } }
    Component { id: page; Scroll { bare: true; clickable: false; date: clock.date } }
    Component { id: chest; Chest { bare: true; clickable: false; lid: 1 } }
    Component { id: beacon; Beacon { bare: true; clickable: false; kind: SystemState.netKind } }
    Component { id: norse; Norse { bare: true; clickable: false } }
    Component { id: mill; Mill { bare: true; clickable: false } }
    Component { id: fire; Fire { bare: true; clickable: false; on: true } }
    Component { id: field; Field { bare: true; clickable: false; load: 70 } }
    Component { id: coin; Item { width: 60; height: 52; Coin { x: 12; y: 5 } } }

    // The rose of a map, over the lower left corner
    Item {
        anchors.fill: parent; anchors.margins: 9; clip: true
        Item { id: rose; readonly property real s: Math.max(1.6, Math.min(keep.full.width, keep.full.height) / 230)
            x: 34 * s; y: parent.height - 26 * s; scale: s; rotation: keep.open ? 0 : -14; opacity: keep.open ? (keep.light ? 0.16 : 0.10) : 0
            Behavior on rotation { NumberAnimation { duration: 1100; easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: 600 } }
            readonly property color ink: keep.light ? "#7a4e18" : M.gold.lit
            Repeater { model: [34, 31, 20]; Rectangle { required property real modelData; x: -modelData; y: -modelData; width: 2 * modelData; height: width; radius: modelData; color: "transparent"; antialiasing: true; border { width: 1; color: rose.ink } } }
            Repeater { model: 16; Item { required property int index; rotation: index * 22.5
                Vec { readonly property real r: index % 4 === 0 ? 46 : index % 2 === 0 ? 29 : 18; d: "M0 0L" + r * 0.11 + " " + -r * 0.16 + "L0 " + -r + "Z"; a: rose.ink }
                Vec { readonly property real r: index % 4 === 0 ? 46 : index % 2 === 0 ? 29 : 18; d: "M0 " + -r + "L" + -r * 0.11 + " " + -r * 0.16 + "L0 0Z"; line: rose.ink; w: 0.6 } } } }
    }

    // ---- Frame ----
    component Ring: Rectangle { property real at: 0; anchors.fill: parent; anchors.margins: at; radius: Math.max(0, keep.radius - at); color: "transparent"; antialiasing: true }
    Ring { border { width: 1; color: "#140a03" } }
    Ring { at: 1; border { width: 1.5; color: M.gold.lit } }
    Ring { at: 2.5; border { width: 5; color: M.wood.lo } }
    Ring { at: 2.5; border { width: 2; color: M.wood.mid } }
    Ring { at: 7; border { width: 1; color: M.gold.mid } }
    Ring { at: 8; border { width: 3; color: keep.light ? "#287a4e18" : "#40000000" } }
    // Light from above on the upper gilt
    Rectangle { x: keep.radius; y: 1; width: Math.max(0, parent.width - 2 * keep.radius); height: 1.5; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.gold.lit } GradientStop { position: 0.5; color: "#fffbe6" } GradientStop { position: 1; color: M.gold.lit } } }
    // Forged plates on the corners
    Repeater { model: 4
        Item { required property int index; x: index % 2 ? keep.width : 0; y: index > 1 ? keep.height : 0
            transform: Scale { xScale: index % 2 ? -1 : 1; yScale: index > 1 ? -1 : 1 }
            opacity: Math.min(1, Math.max(0, (Math.min(keep.width, keep.height) - 60) / 60))
            Vec { d: "M0.5 26V12A11.5 11.5 0 0 1 12 0.5H26C24 3 24.6 7 20 8.4C15.6 9.6 14.6 9.4 12.2 12.2C9.4 14.6 9.6 15.6 8.4 20C7 24.6 3 24 0.5 26Z"; a: index > 1 ? M.gold.mid : M.gold.hi; b: index > 1 ? M.gold.lit : M.gold.mid; y0: 0; y1: 26 }
            Vec { d: "M0.5 26V12A11.5 11.5 0 0 1 12 0.5H26C24 3 24.6 7 20 8.4C15.6 9.6 14.6 9.4 12.2 12.2C9.4 14.6 9.6 15.6 8.4 20C7 24.6 3 24 0.5 26Z"; line: "#4a2a0a"; w: 0.9 }
            Vec { d: "M4 18.5C4.6 11 11 4.6 18.5 4"; line: M.gold.lo; w: 1.1 }
            Rectangle { x: 6; y: 6; width: 5; height: 5; radius: 2.5; gradient: Gradient { GradientStop { position: 0; color: "#fffbe6" } GradientStop { position: 1; color: M.gold.lo } } } } }
}

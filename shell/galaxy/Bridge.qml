// The ground of an island or a sheet: a window of the bridge, space behind it.
import QtQuick
import Quickshell
import "../tiles"
import "../services"
import "Mat.js" as M
Item {
    id: b
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius: 8
    SystemClock { id: clock; precision: SystemClock.Hours }
    TilePanel {
        anchors.fill: parent
        sign: b.sign; open: b.open; sheet: b.sheet; full: b.full; radius: b.radius
        high: "#152231"; low: "#070b11"
        strength: ({ activity: 0.2, power: 0.36, net: 0.4, system: 0.42, launcher: 0.55, notifications: 0.5, weather: 0.6, passwords: 0.5, capture: 0.5, shortcuts: 0.4 })[sign] ?? 0.72
        own: ({ launcher: port, calendar: coords, notifications: dish, net: gate, speed: gate, settings: home, power: core, activity: power, system: dome, media: giant, bt: gas })
    }
    component Far: Item { id: far; property int kind; width: 60; height: 52; Ball { x: 34; y: 22; r: 21; kind: far.kind } }
    Component { id: port; Port { bare: true; clickable: false } }
    Component { id: coords; Coords { bare: true; clickable: false; date: clock.date } }
    Component { id: dish; Dish { bare: true; clickable: false; fresh: true } }
    Component { id: gate; Gate { bare: true; clickable: false; kind: SystemState.netKind === "none" ? "none" : "ethernet" } }
    Component { id: core; Core { bare: true; clickable: false; on: true } }
    Component { id: power; Power { bare: true; clickable: false; load: 70 } }
    Component { id: dome; Dome { bare: true; clickable: false } }
    Component { id: home; Far { kind: 3 } }
    Component { id: giant; Far { kind: 6 } }
    Component { id: gas; Far { kind: 4 } }
    Item { anchors.fill: parent; anchors.margins: 6; clip: true; opacity: b.open ? 0.8 : 0; Behavior on opacity { NumberAnimation { duration: 700 } }
        Stars { width: b.full.width; height: b.full.height; count: Math.min(110, b.full.width * b.full.height / 5200); k: 1.1 } }
    // ---- Frame ----
    function plate(m, c) { const w = width - m, h = height - m; return "M" + (m + c) + " " + m + "H" + (w - c) + "L" + w + " " + (m + c) + "V" + (h - c) + "L" + (w - c) + " " + h + "H" + (m + c) + "L" + m + " " + (h - c) + "V" + (m + c) + "Z"; }
    Rectangle { anchors.fill: parent; radius: b.radius; color: "transparent"; antialiasing: true; border { width: 1.4; color: M.hull.mid } }
    Rectangle { x: b.radius; width: Math.max(0, parent.width - 2 * b.radius); height: 1.4; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.hull.mid } GradientStop { position: 0.5; color: M.hull.hi } GradientStop { position: 1; color: M.hull.mid } } }
    Rectangle { anchors.fill: parent; anchors.margins: 5; radius: Math.max(0, b.radius - 4); color: "transparent"; antialiasing: true; border { width: 1; color: "#30506f8c" } }
    // The light over the window
    Item { x: parent.width / 2; readonly property real w: Math.min(260, b.width * 0.36)
        Vec { d: "M" + -parent.w / 2 + " 0H" + parent.w / 2 + "L" + (parent.w / 2 - 9) + " 6H" + (-parent.w / 2 + 9) + "Z"; a: M.hull.lit; b: M.hull.lo; y0: 0; y1: 6 }
        Rectangle { width: (parent.w - 34) * (b.open ? 1 : 0); x: -width / 2; y: 2.2; height: 1.8; radius: 0.9; color: M.beam.lit; Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } } }
    Repeater { model: 4; Item { required property int index; x: index % 2 ? b.width : 0; y: index > 1 ? b.height : 0
        transform: Scale { xScale: index % 2 ? -1 : 1; yScale: index > 1 ? -1 : 1 }
        Vec { d: "M0.7 24V" + b.radius + "A" + (b.radius - 0.7) + " " + (b.radius - 0.7) + " 0 0 1 " + b.radius + " 0.7H24L20 5.4H10L5.4 10V20Z"; a: index > 1 ? M.hull.mid : M.hull.hi; b: index > 1 ? M.hull.lit : M.hull.lo; y0: 0; y1: 24 }
        Rectangle { x: 5.6; y: 5.6; width: 2.4; height: 2.4; radius: 1.2; color: M.beam.lit } } }
}

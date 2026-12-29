// The ground of an island or a sheet: a stage. The curtain goes up when it opens.
import QtQuick
import Quickshell
import Quickshell.Widgets
import "../tiles"
import "../services"
import "Mat.js" as M
Item {
    id: b
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius: 22
    SystemClock { id: clock; precision: SystemClock.Hours }
    property real shut: open ? 0 : 1
    Behavior on shut { NumberAnimation { duration: b.open ? 820 : 160; easing.type: Easing.InOutCubic } }
    property real chase: 0
    onOpenChanged: if (open) lights.restart()
    NumberAnimation { id: lights; target: b; property: "chase"; from: 0; to: 9; duration: 2600; easing.type: Easing.OutQuad }
    TilePanel {
        anchors.fill: parent
        sign: b.sign; open: b.open; sheet: b.sheet; full: b.full; radius: b.radius
        high: "#5a1440"; low: "#1d0a2c"
        strength: ({ activity: 0.32, system: 0.34, settings: 0.4, launcher: 0.42, calendar: 0.4, notifications: 0.5, weather: 0.4, shortcuts: 0.4, passwords: 0.55 })[sign] ?? 0.6
        own: ({ launcher: tent, calendar: seal, weather: sky, notifications: monkey, capture: photo, passwords: lock, net: cans, speed: cans, bt: tooth, settings: bear, power: cup, activity: hamster, shortcuts: piano, system: strong, media: disco })
    }
    Component { id: tent; Tent { bare: true; clickable: false; live: b.open ? 1 : 0; time: 0.4 } }
    Component { id: seal; Seal { bare: true; clickable: false; date: clock.date } }
    Component { id: sky; Sky { bare: true; clickable: false; sky: SystemState.weatherSky } }
    Component { id: monkey; Monkey { bare: true; clickable: false; fresh: true } }
    Component { id: photo; Paparazzo { bare: true; clickable: false } }
    Component { id: lock; Padlock { bare: true; clickable: false } }
    Component { id: cans; Cans { bare: true; clickable: false; kind: SystemState.netKind } }
    Component { id: tooth; Tooth { bare: true; clickable: false } }
    Component { id: bear; Roller { bare: true; clickable: false } }
    Component { id: cup; Cup { bare: true; clickable: false; on: true } }
    Component { id: hamster; Hamster { bare: true; clickable: false; load: 40 } }
    Component { id: piano; Piano { bare: true; clickable: false } }
    Component { id: strong; Strongman { bare: true; clickable: false; score: "" } }
    Component { id: disco; Item { width: 60; height: 52; Mirrorball { x: 10; y: 4; angle: 20 } } }
    // ---- Curtain ----
    ClippingRectangle { anchors.fill: parent; anchors.margins: 5; radius: Math.max(0, b.radius - 5); color: "transparent"; visible: b.shut > 0.001
        Repeater { model: 2; Item { id: half; required property int index; readonly property real w: parent.width / 2 * b.shut; x: index ? parent.width - w : 0; width: w; height: parent.height
            Repeater { model: 7; Rectangle { required property int index; x: index * half.width / 7; width: half.width / 7 + 0.6; height: half.height; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: M.velvet.lo } GradientStop { position: 0.45; color: M.velvet.lit } GradientStop { position: 1; color: M.velvet.lo } } } }
            Rectangle { x: half.index ? 0 : parent.width - 5; width: 5; height: parent.height; color: M.brass.lit } } } }
    // ---- Frame ----
    Item { x: Math.max(12, b.radius); y: 4.4; width: Math.max(0, b.width - 2 * x); readonly property int n: Math.max(1, Math.round(width / 15))
        id: valance
        Repeater { model: valance.n; Rectangle { required property int index; x: index * valance.width / valance.n; width: valance.width / valance.n + 0.4; height: 7.4; bottomLeftRadius: 7; bottomRightRadius: 7; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: index % 2 ? "#e8d8b8" : M.velvet.lo } GradientStop { position: 1; color: index % 2 ? M.cream : M.velvet.lit } } } } }
    Rectangle { anchors.fill: parent; radius: b.radius; color: "transparent"; antialiasing: true; border { width: 5; color: M.brass.mid } }
    Rectangle { anchors.fill: parent; anchors.margins: 0.5; radius: b.radius; color: "transparent"; antialiasing: true; border { width: 1; color: M.brass.hi } }
    Rectangle { anchors.fill: parent; anchors.margins: 4.4; radius: Math.max(0, b.radius - 4.4); color: "transparent"; antialiasing: true; border { width: 1; color: M.brass.deep } }
    Bulbs { anchors.fill: parent; r: b.radius; inset: 2.5; size: 3; gap: 13; run: Math.floor(b.chase * 4) / 2 % 1 }
}

// The ground of an island or a sheet: the material of a tile, and its scene
// large in the upper corner, where it fades into the ground.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../theme"
import "../services"
import "Sun.js" as Sun
import "Tones.js" as Tones
Item {
    id: panel
    property string sign
    property bool open: true
    property bool sheet: false
    property size full
    property real radius: 26
    readonly property var t: Tones.make(Theme.accent, Theme.lightBase, 1)
    readonly property real h: Tones.lch(Theme.accent).h
    readonly property real k: Math.min(1, Tones.lch(Theme.accent).C / 0.07)
    property color high: Theme.lightBase ? Tones.rgb(0.975, 0.018 * k, h) : Tones.rgb(0.285, 0.050 * k, h)
    property color low: Theme.lightBase ? Tones.rgb(0.915, 0.036 * k, h) : Tones.rgb(0.180, 0.036 * k, h)
    SystemClock { id: clock; precision: SystemClock.Hours }
    property var own: ({})               // scenes of another look, by sign
    readonly property var scenes: ({ launcher: isola, calendar: date, weather: sky, notifications: bell, capture: lens, passwords: lock, net: link, bt: blue,
        settings: gear, power: awake, activity: cpu, shortcuts: keys, system: shield, speed: link, media: disc })
    // How much of it shows: what is bright, or lies behind a table, stays back
    property real strength: ({ calendar: 0.15, activity: 0.22, system: 0.30, shortcuts: 0.30, speed: 0.30, weather: 0.6 })[sign] ?? 0.42
    Component { id: isola; IsolaTile { bare: true; clickable: false; live: panel.open ? 1 : 0 } }
    Component { id: date; DateTile { bare: true; clickable: false; date: clock.date } }
    Component { id: sky; WeatherTile { bare: true; clickable: false; sky: SystemState.weatherSky; temp: ""; day: Sun.now(clock.date, Settings.weather).day } }
    Component { id: bell; BellTile { bare: true; clickable: false;} }
    Component { id: lens; LensTile { bare: true; clickable: false;} }
    Component { id: lock; LockTile { bare: true; clickable: false;} }
    Component { id: link; LinkTile { bare: true; clickable: false; kind: SystemState.netKind } }
    Component { id: blue; BluetoothTile { bare: true; clickable: false;} }
    Component { id: gear; GearTile { bare: true; clickable: false;} }
    Component { id: awake; AwakeTile { bare: true; clickable: false;} }
    Component { id: cpu; CpuTile { bare: true; clickable: false;} }
    Component { id: keys; KeyboardTile { bare: true; clickable: false;} }
    Component { id: disc
        Item { width: 60; height: 52
            Repeater { model: [27, 24.5, 22, 19.5, 17, 14.5]; Rectangle { required property real modelData; x: 32 - modelData; y: 25 - modelData; width: 2 * modelData; height: width; radius: width / 2; antialiasing: true
                color: modelData === 27 ? panel.t.bottom : "transparent"; border.width: 0.35; border.pixelAligned: false; border.color: Tones.alpha(panel.t.hi, 0.5) } }
            Rectangle { x: 22; y: 15; width: 20; height: 20; radius: 10; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: panel.t.hi } GradientStop { position: 1; color: panel.t.mid } } }
            Rectangle { x: 30; y: 23; width: 4; height: 4; radius: 2; antialiasing: true; color: panel.t.deep } } }
    Component { id: shield; ShieldTile { bare: true; clickable: false; score: "" } }

    Rectangle {
        anchors.fill: parent
        radius: panel.radius
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(panel.high, Qt.rgba(1, 1, 1, Theme.lightBase ? 0.9 : 0.24)) }
            GradientStop { position: 0.3; color: Qt.tint(panel.high, Qt.rgba(1, 1, 1, Theme.lightBase ? 0.5 : 0.08)) }
            GradientStop { position: 1; color: Qt.tint(panel.low, Qt.rgba(1, 1, 1, 0.05)) }
        }
    }
    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, panel.radius - 1)
        color: panel.low
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: panel.high } GradientStop { position: 1; color: panel.low } } }
        // Its scene, gone towards the left and the foot
        Item {
            id: scene
            readonly property real big: Math.max(3.6, Math.min(panel.full.width / 130, panel.full.height / 62, 9))
            x: parent.width - 0.90 * width; y: -0.05 * height
            width: (hold.item?.width ?? 60) * big; height: 52 * big
            opacity: panel.open ? panel.strength * (Theme.lightBase ? 1.1 : 1) : 0
            Behavior on opacity { NumberAnimation { duration: panel.open ? 700 : 80; easing.type: Easing.OutCubic } }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: foot; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: side; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Loader { id: hold; active: panel.visible; sourceComponent: panel.own[panel.sign] ?? panel.scenes[panel.sign] ?? isola
                    transformOrigin: Item.TopLeft; scale: scene.big; enabled: false
                    y: panel.open ? 0 : -14
                    Behavior on y { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } } }
            }
        }
        Item { id: side; visible: false; layer.enabled: true; width: scene.width; height: scene.height
            Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.6; color: "white" } } } }
        Item { id: foot; visible: false; layer.enabled: true; width: scene.width; height: scene.height
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.35; color: "white" } GradientStop { position: 1; color: "transparent" } } } }
    }
}

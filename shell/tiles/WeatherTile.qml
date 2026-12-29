// The sky right now. Clouds drift, rain and snow fall while it is looked at.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property string sky: "partly"        // sunny partly cloud fog rain snow pour storm
    property string temp
    property bool day: true
    width: 92
    readonly property bool aside: clear || sky === "storm"     // the number makes room for the sun or the bolt
    readonly property bool wet: sky === "rain" || sky === "pour" || sky === "storm"
    readonly property bool clear: sky === "sunny" || sky === "partly"
    readonly property bool lit: Theme.lightBase && day      // night stays night, also in a light theme
    skyTop: !day ? Tones.rgb(0.30, 0.06, 4.8) : clear ? Tones.rgb(lit ? 0.80 : 0.55, 0.115, 4.35) : Tones.rgb(lit ? 0.80 : sky === "storm" ? 0.34 : 0.46, 0.055, 4.42)
    skyBottom: !day ? Tones.rgb(0.20, 0.05, 4.9) : clear ? Tones.rgb(lit ? 0.93 : 0.40, 0.09, 4.3) : Tones.rgb(lit ? 0.92 : sky === "storm" ? 0.21 : 0.29, 0.045, 4.42)
    property real drift: 0
    NumberAnimation on drift { running: tile.live > 0.01; from: 0; to: 1; duration: 1000; loops: Animation.Infinite }
    Spin { id: rays; speed: tile.hovered ? 24 : 0 }
    readonly property string puff: "M8 23A7 7 0 1 1 9.34 9.13A9.2 9.2 0 0 1 26.57 5.58A7.4 7.4 0 0 1 38.29 10.20A6.4 6.4 0 0 1 38.5 23Z"
    Layer {
        visible: tile.clear
        depth: -0.8
        Item { x: 71; y: tile.sky === "sunny" ? 20 : 17
            Glow { r: 40 + 6 * tile.live; color: tile.day ? "#ffe08a" : "#cfd9ff"; core: 0.75 }
            Item { visible: tile.day; rotation: rays.angle
                Repeater { model: 10; Item { required property int index; rotation: index * 36
                    Vec { d: "M-1.8 -14.5L0 -21L1.8 -14.5Z"; a: "#ffe9ad" } } } }
            Rectangle { x: -11; y: -11; width: 22; height: 22; radius: 11; gradient: Gradient { GradientStop { position: 0; color: tile.day ? "#fff6d8" : "#ffffff" } GradientStop { position: 1; color: tile.day ? "#ffb63d" : "#b9c6ee" } } } }
    }
    Layer {
        visible: tile.sky !== "sunny"
        depth: -0.2
        Vec { x: 2 - 5 * tile.live; y: -7; d: tile.puff; scale: 0.95; a: Qt.rgba(1, 1, 1, tile.lit ? 0.9 : 0.34); b: Qt.rgba(1, 1, 1, tile.lit ? 0.4 : 0.10); y0: 0; y1: 23; visible: !tile.clear }
        Vec { x: 46 + 4 * tile.live; y: tile.clear ? 18 : -3; d: tile.puff; a: Qt.rgba(1, 1, 1, tile.lit ? 1 : 0.62); b: Qt.rgba(1, 1, 1, tile.lit ? 0.6 : 0.26); y0: 0; y1: 23 }
    }
    Layer {
        visible: tile.wet || tile.sky === "snow"
        depth: 0.5
        Repeater { model: tile.sky === "pour" ? 16 : 11
            Item { required property int index
                readonly property bool snow: tile.sky === "snow"
                readonly property real p: ((index * 0.618) % 1 + tile.drift * (snow ? 1 : 2)) % 1
                x: (index * 34 + 9 * (index % 3)) % 92 - (snow ? 3 * Math.sin(6.28 * (p + index / 5)) : 7 * p); y: 12 + 46 * p
                opacity: Math.min(1, p * 5)
                Rectangle { visible: !parent.snow; width: 1.7; height: 9; radius: 0.85; rotation: 9; gradient: Gradient { GradientStop { position: 0; color: "#00bfe0ff" } GradientStop { position: 1; color: tile.lit ? "#3f86c8" : "#d6ecff" } } }
                Rectangle { visible: parent.snow; width: index % 3 ? 2.6 : 3.6; height: width; radius: 2; color: "white" } } }
    }
    Layer {
        visible: tile.sky === "storm"
        depth: 0.3
        Vec { id: bolt; x: 63; y: 17; d: "M8 0L0 15H6L2 28L15 10H8L13 0Z"; a: "#fff3c0"; b: "#ffc74a"; y0: 0; y1: 28
            SequentialAnimation on opacity { running: tile.live > 0.3; loops: Animation.Infinite; onStopped: bolt.opacity = 1
                NumberAnimation { to: 0.15; duration: 60 } NumberAnimation { to: 1; duration: 40 } NumberAnimation { to: 0.3; duration: 90 } NumberAnimation { to: 1; duration: 60 } PauseAnimation { duration: 1100 } } }
    }
    Layer {
        visible: tile.sky === "fog"
        depth: 0.4
        Repeater { model: 4; Rectangle { required property int index; x: -10 + index * 13 + (index % 2 ? -8 : 8) * tile.live; y: 16 + index * 9; width: 66; height: 5; radius: 2.5; color: "white"; opacity: 0.26 } }
    }
    Layer { depth: 0.9; Num { x: tile.aside ? 30 : 46; y: tile.aside ? 30 : 29; size: 22; text: tile.temp; color: tile.lit ? "#14202e" : "white"; shade: Qt.rgba(0, 0, 0, tile.lit ? 0 : 0.42) } }
}

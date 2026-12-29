// The day as an arc over the horizon: the sun stands where the time is, at
// night the moon goes the same way among the stars.
import QtQuick
import "../theme"
import "../services"
import "Sun.js" as Sun
import "Tones.js" as Tones
Tile {
    id: tile
    property date date
    width: 132
    readonly property var sun: Sun.now(date, Settings.weather)
    readonly property bool day: sun.day
    readonly property real along: sun.along
    readonly property bool lit: Theme.lightBase && day      // night stays night, also in a light theme
    readonly property real dusk: day ? Math.pow(Math.abs(2 * along - 1), 4) : 0
    // First and last light: the hour before sunrise and after sunset
    readonly property real twilight: day ? 0 : Math.pow(Math.abs(2 * along - 1), 16)
    function sky(l, c, h, w) { return Tones.rgb(l, c, h); }
    // Day blue, warm towards the edges of the day, deep at night
    skyTop: tile.lit ? sky(0.86, 0.06, 4.35) : day ? sky(0.44 - 0.12 * dusk, 0.085, 4.4 + 0.5 * dusk) : sky(0.27, 0.06, 4.8)
    skyBottom: tile.lit ? (sky(0.96 - 0.06 * dusk, 0.03 + 0.05 * dusk, dusk > 0.4 ? 1.0 : 4.3)) : day ? sky(0.36 + 0.1 * dusk, 0.06 + 0.07 * dusk, dusk > 0.4 ? 0.8 : 4.1) : Qt.tint(sky(0.17, 0.045, 4.9), Tones.rgb(0.46, 0.12, 0.8, 0.9 * twilight))
    // Steep at the ends and flat on top, so the light passes above the digits
    function orbit(k) { const u = 2 * k - 1; return Qt.point(66 + 57 * u, 45 - 36.5 * (1 - Math.pow(Math.abs(u), 3.4))); }
    readonly property point here: orbit(along)
    Layer {
        depth: -1
        Repeater { model: tile.day ? 0 : 16
            Rectangle { id: st; required property int index; x: (index * 47 + 13) % 128; y: (index * 23 + 5) % 34; width: index % 4 ? 1.3 : 2; height: width; radius: 1; color: "white"; opacity: 0.35 + 0.4 * (index % 3) / 2
                SequentialAnimation on opacity { running: tile.live > 0.3; loops: Animation.Infinite; PauseAnimation { duration: st.index * 60 } NumberAnimation { to: 1; duration: 500 } NumberAnimation { to: 0.3; duration: 700 } } } }
        Vec { d: { let s = ""; for (let i = 0; i <= 40; i++) { const p = tile.orbit(i / 40); s += (i ? "L" : "M") + p.x.toFixed(2) + " " + p.y.toFixed(2); } return s; } line: Qt.rgba(1, 1, 1, tile.lit ? 0.7 : 0.26); w: 1.4; dash: [0.1, 3.2] }
    }
    Layer {
        depth: -0.3
        Item {
            x: tile.here.x; y: tile.here.y
            Glow { r: 34 + 8 * tile.live; color: tile.day ? "#ffc96b" : "#cfd9ff"; core: 0.75 }
            Rectangle { x: -5.5; y: -5.5; width: 11; height: 11; radius: 5.5; gradient: Gradient { GradientStop { position: 0; color: tile.day ? "#fff3cf" : "#ffffff" } GradientStop { position: 1; color: tile.day ? "#ffb84d" : "#b9c6ee" } } }
        }
    }
    Layer {
        depth: 0.4
        // The sea with a glint below the light
        Vec { d: "M-4 44H136V56H-4Z"; a: Qt.rgba(0, 0, 0, tile.lit ? 0.10 : 0.34); b: Qt.rgba(0, 0, 0, tile.lit ? 0.04 : 0.2); y0: 44; y1: 52 }
        Repeater { model: 3; Rectangle { required property int index; readonly property real w: [20, 13, 6][index] * (1 + 0.25 * tile.live * (index % 2 ? -1 : 1)); width: w; height: 1.3; radius: 0.7; x: tile.here.x - w / 2; y: 45.6 + index * 2.3; color: tile.day ? "#ffe0a0" : "#dfe6ff"; opacity: 0.75 - 0.18 * index } }
    }
    Layer { depth: 0.9; Num { x: 66; y: 30; size: 27; text: Qt.formatDateTime(tile.date, "HH:mm"); color: tile.lit ? "#14202e" : "white"; shade: Qt.rgba(0, 0, 0, tile.lit ? 0 : 0.4) } }
}

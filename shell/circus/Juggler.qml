// The time, juggled. The figures come down where they belong.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property date date
    width: 158; paint: "#1673c4"; by: 26
    readonly property string digits: Qt.formatDateTime(date, "HHmm")
    property real toss: 0                // how many places every figure has gone on
    readonly property bool flying: throwing.running
    onLiveChanged: if (live > 0.2 && !flying) throwing.start()
    onDigitsChanged: if (ready && !flying) throwing.start()
    property bool ready: false
    Component.onCompleted: ready = true
    SequentialAnimation { id: throwing
        NumberAnimation { target: tile; property: "toss"; from: 0; to: 8; duration: 4200; easing.type: Easing.InOutSine }
        ScriptAction { script: { tile.toss = 0; } } }
    readonly property var homes: [21, 50, 108, 137]
    // Where a figure is, u places along: three short hops, then back over everything
    function spot(u) {
        const i = Math.floor(u) % 4, f = u - Math.floor(u), k = f < 0.3 ? 0 : (f - 0.3) / 0.7, a = homes[i], b = homes[(i + 1) % 4];
        const s = k * k * (3 - 2 * k), h = [15, 22, 15, 26][i];
        return Qt.point(a + (b - a) * s, 29.5 + 5 * Math.sin(Math.PI * Math.min(1, f / 0.3)) * (flying ? 1 : 0) - h * 4 * k * (1 - k) * (i === 3 ? 0.98 : 0.8));
    }
    Layer { depth: -0.4
        Vec { d: "M-2 47H162V56H-2Z"; a: "#ffd98a"; b: "#c98d4a"; y0: 46; y1: 52 } Repeater { model: 8; Vec { required property int index; x: 10 + index * 20; y: 49.6; d: M.star(2, 0.45); a: "#a0602a"; opacity: 0.6 } } }
    Layer { depth: 0.5
        // Sleeves and gloves
        Repeater { model: 2; Item { id: arm; required property int index; readonly property int s: index ? 1 : -1; x: 79; readonly property real up: tile.flying ? 5 * Math.sin(tile.toss * 6.283 + index * 2.4) : 0
            Vec { d: "M" + 9 * arm.s + " 46Q" + 17 * arm.s + " 52 " + 17.6 * arm.s + " " + (43 - arm.up); line: "#ffcf3c"; w: 6 }
            Rectangle { x: 17.6 * arm.s - 4.4; y: 36.5 - arm.up; width: 8.8; height: 8; radius: 4; color: "white"; antialiasing: true; border { width: 0.8; color: "#c0b0b8" } } } }
        Vec { d: "M67 54C67 46 72 42.6 79 42.6C86 42.6 91 46 91 54Z"; a: M.gold; b: M.orange; y0: 42; y1: 54 }
        Vec { d: "M68 43C72 39 86 39 90 43C87 47.6 71 47.6 68 43Z"; a: "#ffffff"; b: "#c8dcff"; y0: 39; y1: 47 }
        Clownhead { x: 79; y: 26.5 + (tile.flying ? 1.2 * Math.sin(tile.toss * 12.6) : 0); scale: 0.98; joy: tile.flying ? 1 : 0.15; wide: tile.flying ? 1.15 : 1; tip: tile.flying ? 0.35 + 0.3 * Math.sin(tile.toss * 12.6) : 0
            readonly property real w: tile.toss * 1.5708; look: tile.flying ? Qt.point(Math.cos(w), -0.8) : Qt.point(tile.px, tile.py) } }
    Layer { depth: 1; visible: !tile.bare
        Repeater { model: 4
            Item { id: ball; required property int index; readonly property point at: tile.spot(index + tile.toss); x: at.x; y: at.y; rotation: tile.flying ? 180 * Math.sin(Math.min(1, tile.toss / 8) * Math.PI) * (index % 2 ? 1 : -1) * 2 : 0
                readonly property color c: [M.red, "#f2a81d", "#2fae5a", "#e0499a"][index]
                Rectangle { x: -14.4; y: -14.4; width: 28.8; height: 28.8; radius: 14.4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(ball.c, 1.35) } GradientStop { position: 1; color: Qt.darker(ball.c, 1.45) } } border { width: 1; color: Qt.darker(ball.c, 1.9) } }
                Vec { d: "M-9 -7.6Q-5.6 -12 -0.6 -12"; line: "#a0ffffff"; w: 2 }
                Fig { text: tile.digits[ball.index]; size: 25; edge: Qt.darker(ball.c, 2.2) } } } }
}

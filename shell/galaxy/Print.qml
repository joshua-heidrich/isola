// A window is printed: drones weld it line by line out of its hologram.
import QtQuick
import "../stage"
import "../tiles"
Act {
    id: act
    property rect at
    ms: 2100
    readonly property real a: 0.16
    readonly property real b: 0.80
    readonly property real done: span(a, b)
    readonly property real line: at.y + at.height * (1 - done)        // everything below is there
    readonly property real time: t * ms / 1000
    readonly property real grid: 1 - span(0.80, 0.92)
    readonly property int hands: Math.max(2, Math.min(5, Math.round(at.width / 420)))
    readonly property real big: Math.max(1.15, Math.min(1.9, at.height / 620))
    Wall { visible: act.done < 1; scene: act.scene; x: act.at.x; y: act.at.y; width: act.at.width; height: act.line - act.at.y }
    // ---- The hologram ----
    Item { x: act.at.x; y: act.at.y; width: act.at.width; height: (act.line - act.at.y); clip: true
        Rectangle { width: act.at.width; height: act.at.height * act.out(act.span(0, 0.12)); y: act.at.height - height; gradient: Gradient { GradientStop { position: 0; color: "#50104a72" } GradientStop { position: 1; color: "#c0082338" } }
            clip: true
            Repeater { model: Math.ceil(act.at.width / 60); Rectangle { required property int index; x: index * 60; width: index % 4 ? 1 : 2; height: act.at.height; color: index % 4 ? "#3a62c8ff" : "#7a8ad8ff" } }
            Repeater { model: Math.ceil(act.at.height / 60); Rectangle { required property int index; y: parent.height - index * 60; height: index % 4 ? 1 : 2; width: act.at.width; color: index % 4 ? "#3a62c8ff" : "#7a8ad8ff" } }
            // The shape to come: a head line, a side, a few rows
            Item { opacity: 0.75; y: parent.height - act.at.height
                component L: Rectangle { color: "transparent"; border { width: 2; color: "#8adcff" } radius: 8 }
                L { x: 24; y: 24; width: act.at.width - 48; height: 46 } L { x: 24; y: 88; width: act.at.width * 0.22; height: act.at.height - 112 } L { x: 42 + act.at.width * 0.22; y: 88; width: act.at.width * 0.78 - 66; height: act.at.height - 112 }
                Repeater { model: Math.floor((act.at.height - 160) / 44); Rectangle { required property int index; x: 70 + act.at.width * 0.22; y: 116 + index * 44; width: act.at.width * (0.3 + 0.36 * act.rnd(index)); height: 3; color: "#a05ab8e8" } } }
            Rectangle { width: act.at.width; height: 3; y: (act.time * 700) % Math.max(1, act.at.height); color: "#90c8f4ff" } } }
    // ---- What has just been welded still glows ----
    Rectangle { visible: act.done > 0 && act.t < 0.95; x: act.at.x; width: act.at.width; y: act.line; height: Math.min(130, act.at.y + act.at.height - act.line); opacity: 1 - act.span(0.80, 0.93); gradient: Gradient { GradientStop { position: 0; color: "#f0c8f6ff" } GradientStop { position: 0.12; color: "#b04ab4f0" } GradientStop { position: 1; color: "#004ab4f0" } } }
    Rectangle { visible: act.done > 0 && act.t < 0.9; opacity: act.grid; x: act.at.x - 26; width: act.at.width + 52; y: act.line - 2; height: 4; radius: 2; color: "#f4fdff" }
    // Clamps at the corners
    Repeater { model: 4; Item { required property int index; readonly property bool r: index % 2 === 1; readonly property bool l: index > 1; readonly property real off: 90 * (1 - act.out(act.span(0, 0.1))) + 160 * act.inn(act.span(0.84, 0.97))
        x: act.at.x + (r ? act.at.width + 12 + off : -12 - off); y: act.at.y + (l ? act.at.height + 12 + off : -12 - off); opacity: act.during(0, 0.98, 0.06)
        transform: Scale { xScale: r ? -1 : 1; yScale: l ? -1 : 1 }
        Vec { d: "M0 0H64L56 10H14Q10 10 10 14V56L0 64Z"; a: "#eaf2fa"; b: "#5b6f88"; y0: 0; y1: 64 } Vec { d: "M4 60V8Q4 4 8 4H60"; line: "#ffb84a"; w: 2.4 } Glow { x: 5; y: 5; r: 26; color: "#7fe0ff"; core: 0.7 } } }
    // ---- Drones ----
    Repeater { model: act.hands
        Drone { required property int index; readonly property real come: act.out(act.span(0.02 + 0.02 * index, 0.18 + 0.02 * index)); readonly property real go: act.inn(act.span(0.82 + 0.015 * index, 1)); readonly property real cell: act.at.width / act.hands
            readonly property real home: act.at.x + cell * (index + 0.5) + cell * 0.42 * Math.sin(act.time * (5.4 + index * 0.6) + index * 2)
            size: act.big; spin: act.time * 26 + index
            x: home + (index % 2 ? 1 : -1) * (700 * (1 - come) + 900 * go); y: Math.max(56, act.line - 118 * act.big + 9 * Math.sin(act.time * 8 + index)) - 420 * (1 - come) - 500 * go
            rotation: 9 * Math.cos(act.time * (5.4 + index * 0.6) + index * 2) * (1 - go) + (index % 2 ? 26 : -26) * go
            beam: act.done > 0 && act.done < 1 ? Math.max(8, (act.line - y) / size - 20) : 0 } }
    // The tag
    Item { x: act.at.x + act.at.width - 236; y: Math.max(act.at.y + 18, act.line - 62); opacity: act.during(0.06, 0.9, 0.05)
        Rectangle { width: 218; height: 34; radius: 4; color: "#d0081a2a"; border { width: 1; color: "#7fd8ff" } }
        Text { x: 12; y: 8; text: act.done < 1 ? "CONSTRUCTION" : "ONLINE"; color: act.done < 1 ? "#a8e4ff" : "#9df0a8"; font { family: "DejaVu Sans Condensed"; pixelSize: 15; bold: true; letterSpacing: 1.5 } }
        Text { x: 206 - width; y: 8; text: Math.round(act.done * 100) + " %"; color: "white"; font { family: "DejaVu Sans Condensed"; pixelSize: 15; bold: true } } }
}

// One drawing of Glyphs.js: solid, in two weights, dense at the head and gone
// towards the foot, where the value stands. With a `level` it fills up. `run`
// (0..1) sends one light across it.
import QtQuick
import QtQuick.Shapes
import "../tiles/Tones.js" as Tones
import "Glyphs.js" as Glyphs
Item {
    id: g
    property string name
    property color color: "white"
    property color light: color          // of the light, and of what fills it
    property real strength: 1
    property real size: 1
    property real foot: 0.14             // what is left at the foot
    property real level: -1              // 0..1
    property real run: 0
    property real rise: 60               // height of the shade
    // It stands still while the glyph turns
    readonly property real sx: -g.rise / 2 * Math.sin(rotation * Math.PI / 180)
    readonly property real sy: -g.rise / 2 * Math.cos(rotation * Math.PI / 180)
    readonly property var art: Glyphs.all[name] ?? ({})
    width: 0; height: 0
    scale: size
    visible: opacity > 0
    opacity: strength
    component Part: Shape {
        id: p
        property string d
        property color tint: g.color
        property real k: 1
        property real end: g.foot
        visible: d !== ""
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillRule: g.art.wind ? ShapePath.WindingFill : ShapePath.OddEvenFill
            fillGradient: LinearGradient { x1: g.sx; x2: -g.sx; y1: g.sy; y2: -g.sy
                GradientStop { position: 0; color: Tones.alpha(p.tint, p.k) }
                GradientStop { position: 0.38; color: Tones.alpha(p.tint, p.k * (0.80 + 0.2 * p.end)) }
                GradientStop { position: 1; color: Tones.alpha(p.tint, p.k * p.end) } }
            PathSvg { path: p.d } }
    }
    Part { d: g.art.b ?? ""; k: 0.46 }
    Part { d: g.art.c ?? ""; k: g.level < 0 ? 0.92 : 0.36 }
    Part { d: g.art.a ?? ""; k: 0.95 }
    // The part in use, up to its edge
    Shape {
        id: gauge
        visible: g.level >= 0 && !!g.art.g
        readonly property bool side: !!g.art.side
        readonly property real from: side ? g.art.side[0] : 30
        readonly property real to: side ? g.art.side[1] : -30
        readonly property real at: Math.max(0.0005, Math.min(0.9985, g.level))
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1
            fillGradient: LinearGradient { x1: gauge.side ? gauge.from : 0; x2: gauge.side ? gauge.to : 0; y1: gauge.side ? 0 : gauge.from; y2: gauge.side ? 0 : gauge.to
                GradientStop { position: 0; color: Tones.alpha(g.light, gauge.side ? 0.9 : g.foot * 1.4) }
                GradientStop { position: gauge.at * 0.5; color: Tones.alpha(g.light, gauge.side ? 0.92 : 0.34) }
                GradientStop { position: gauge.at; color: Tones.alpha(g.light, 0.95) }
                GradientStop { position: gauge.at + 0.001; color: Tones.alpha(g.light, 0) }
                GradientStop { position: 1; color: Tones.alpha(g.light, 0) } }
            PathSvg { path: gauge.visible ? g.art.g : "" } }
    }
    Shape {
        visible: g.run > 0 && g.run < 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillRule: g.art.wind ? ShapePath.WindingFill : ShapePath.OddEvenFill
            readonly property real x: -70 + 140 * g.run
            fillGradient: LinearGradient { x1: -70 + 140 * g.run - 22; x2: -70 + 140 * g.run + 22; y1: -8; y2: 8
                GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 0.5; color: "#c0ffffff" } GradientStop { position: 1; color: "#00ffffff" } }
            PathSvg { path: (g.art.a ?? "") + (g.art.c ?? "") } }
    }
}

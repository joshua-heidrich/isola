// The curves of a Spark on milk glass: lines of clear glass that glide with
// the time. A new reading is put on beyond the right edge and comes in from
// there, at the pace at which readings arrive. The curve itself is built once
// for each of them, and in between only moved (Beat.qml).
import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import Quickshell
import "../../theme"
import "../../services"

Item {
    id: trace

    required property Spark host
    readonly property real dx: host.dx

    // Counted in readings: `late` of them are still beyond the edge
    property real late: 0
    property real speed: 1000 / host.interval
    property var last: []
    // Continues what was there, or is it another curve?
    function follows(a, b) {
        if (a.length < 2 || b.length < a.length || b.length > a.length + 1) return false;
        const shift = a.length + 1 - b.length;          // (full: the oldest one has gone)
        for (let i = 1; i <= Math.min(4, a.length - 1); i++) if (a[a.length - i] !== b[b.length - 1 - i]) return false;
        return shift === 0 || b[0] === a[1];
    }
    function arrived() {
        const now = host.values;
        if (!host.flow || !moving) late = 0;
        else if (follows(last, now)) late = Math.min(3, late + 1);
        else late = last.length === 0 && now.length > 1 ? 1 : 0;
        last = now;
        wait = 0;
        measure();
    }
    // Pixels to a unit: a sheet has a scale of its own, and a layer in another resolution than the screen has steps
    property real grain: 1
    function measure() { grain = (trace.QsWindow.window?.devicePixelRatio ?? 1) * Math.max(0.1, trace.mapToItem(null, 0, 1).y - trace.mapToItem(null, 0, 0).y); }
    Connections { target: trace.host; function onValuesChanged() { trace.arrived(); } }
    Component.onCompleted: { last = host.values; measure(); }
    onWidthChanged: measure()

    // A little is always held back, so that a reading that is late does not stop the curve. When
    // none comes any more, it runs in softly
    readonly property real spare: 0.18
    property real wait: 0               // s since the last one
    readonly property real rate: Math.max(24, Math.min(240, 3 * dx * Screen.devicePixelRatio * 1000 / host.interval))
    function step(dt) {
        wait += dt;
        const due = host.interval / 1000 - wait;
        const goal = due > 0 ? Math.max(0, late - spare) / Math.max(0.2, due) : late / 0.5;
        speed += (Math.min(goal, 2.5) - speed) * (1 - Math.exp(-dt / 0.25));
        late = Math.max(0, late - speed * dt);
        if (late < 0.002 && due < -1) { late = 0; Beat.leave(trace); joined = false; }
    }
    readonly property bool moving: host.flow && host.visible && (Window.window?.visible ?? false)
    property bool joined: false
    function board() {
        const on = moving && (late > 0 || wait < 1);
        if (on === joined && !on) return;
        joined = on;
        if (on) Beat.join(trace); else Beat.leave(trace);
    }
    onMovingChanged: { if (!moving) late = 0; board(); }
    onRateChanged: if (joined) Beat.join(trace)
    onLastChanged: if (moving && last.length > 1) { joined = true; Beat.join(trace); }
    Component.onDestruction: Beat.leave(trace)

    // In the coordinates of the newest reading, which is at 0
    readonly property real y0: host.shownMax
    function path(vals, closed) {
        if (vals.length < 2 || width <= 0) return "";
        const f = v => v.toFixed(2), ys = vals.map(v => host.yAt(v / y0)), x0 = -dx * (vals.length - 1);
        // Smooth, and between two readings never above the higher or below the lower one: a slope at each of them
        // that is 0 at a peak, and elsewhere the harmonic mean of the two beside it. (What comes next does not change
        // what has been drawn, but for the last piece, which is beyond the edge then)
        const slope = i => {
            const a = i > 0 ? ys[i] - ys[i - 1] : 0, b = i < ys.length - 1 ? ys[i + 1] - ys[i] : 0;
            return a * b <= 0 ? 0 : 2 * a * b / (a + b);
        };
        let d = "M" + f(x0) + " " + f(ys[0]), m = slope(0);
        for (let i = 1; i < ys.length; i++) {
            const xb = x0 + dx * i, n = slope(i);
            d += "C" + f(xb - dx * 2 / 3) + " " + f(ys[i - 1] + m / 3) + " " + f(xb - dx / 3) + " " + f(ys[i] - n / 3) + " " + f(xb) + " " + f(ys[i]);
            m = n;
        }
        return closed ? d + "L0 " + f(height) + "L" + f(x0) + " " + f(height) + "Z" : d;
    }
    readonly property real shift: width - host.lineWidth + late * dx

    Shape {
        x: trace.shift
        height: trace.height
        visible: trace.host.ground
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillGradient: LinearGradient {
                y2: trace.height
                GradientStop { position: 0; color: Qt.alpha(Theme.chip, 0.62 * Theme.chip.a) }
                GradientStop { position: 1; color: Qt.alpha(Theme.chip, 0) }
            }
            PathSvg { path: trace.host.ground ? trace.path(trace.host.values, true) : "" }
        }
    }

    // A line is one thing: where its pieces meet they lie on each other, and what lets something through
    // would do so less in each of these places. So it is drawn solid, and made clear as a whole
    component Line: Item {
        id: line
        property var values: []
        property color ink: Theme.accent
        property real thick: trace.host.lineWidth
        anchors.fill: parent
        visible: values.length > 1
        opacity: ink.a
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * trace.grain), Math.ceil(height * trace.grain))
        Shape {
            x: trace.shift
            height: trace.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.rgba(line.ink.r, line.ink.g, line.ink.b, 1)
                strokeWidth: line.thick
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: line.visible ? trace.path(line.values, false) : "" }
            }
        }
    }
    // (the second one is told by having no color, and by being finer)
    Line { values: trace.host.values2; ink: trace.host.stroke2; thick: Math.max(1.5, 0.6 * trace.host.lineWidth) }
    Line { values: trace.host.values; ink: trace.host.stroke }
}

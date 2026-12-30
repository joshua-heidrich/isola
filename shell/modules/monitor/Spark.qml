// Filled history line, newest sample at the right edge; an optional
// second, dimmer series underneath. Autoscaled to a round maximum (1, 2,
// 2.5, 5 x 10^n, in KiB/MiB steps for bytes) unless a fixed one is given;
// a new scale eases in instead of snapping.
//
// With `flow` the line glides instead of stepping once a second: the
// canvas is one sample wider than the view, holds the newest sample just
// past the right edge and slides left by one sample over the sampling
// interval, so the newest point arrives at the edge as the next one comes
// in. One repaint per sample - the motion itself is only a translation.
import QtQuick
import QtQuick.Shapes
import "../../theme"

Item {
    id: spark

    property var values: []
    property var values2: []       // optional second, dimmer line
    property real fixedMax: 0
    property real minMax: 1        // autoscale floor (idle noise stays low)
    property real maxCap: 0        // autoscale ceiling (100 for percentages)
    property int unitBase: 1       // 1024 for byte rates: round KiB/MiB steps
    property int capacity: 120     // samples across the full width
    property int interval: 1000    // ms between samples
    // (under milk glass it steps: a sheet that glides without end is drawn without end)
    property bool flow: !Theme.milk
    property color stroke: Theme.accent
    property real lineWidth: 2.5
    // Milk: the area under the line is clear glass, and its edge the line
    property bool open: false
    property bool bare: false      // milk: on a window, only the line

    // The round maximum the data asks for, and the one drawn right now
    readonly property real targetMax: {
        if (fixedMax > 0) return fixedMax;
        const m = roundMax(Math.max(peak() * 1.1, minMax));
        return maxCap > 0 ? Math.min(maxCap, m) : m;
    }
    property real shownMax: targetMax
    Behavior on shownMax { enabled: Theme.glide; NumberAnimation { duration: Theme.milk ? 280 : 500; easing.type: Easing.OutCubic } }

    // Vertical mapping shared with the chart grid: the line stays inside
    readonly property real padTop: lineWidth + 1
    readonly property real padBottom: open ? 6 : lineWidth / 2 + 1     // (nothing is a thin strip, not nothing)
    function yAt(frac) { return height - padBottom - (height - padTop - padBottom) * Math.min(1, Math.max(0, frac)); }

    readonly property real dx: width / Math.max(1, capacity - 2)

    function peak() {
        let m = 0;
        for (const v of values) if (v > m) m = v;
        for (const v of values2) if (v > m) m = v;
        return m;
    }
    function roundMax(m) {
        let unit = 1;
        if (unitBase > 1) while (unit * unitBase <= m) unit *= unitBase;
        const x = m / unit;
        const e = Math.pow(10, Math.floor(Math.log10(x)));
        const f = x / e;
        return (f <= 1 ? 1 : f <= 2 ? 2 : f <= 2.5 ? 2.5 : f <= 5 ? 5 : 10) * e * unit;
    }

    clip: true

    // New samples restart the glide once they are painted, so the old
    // frame never shows at the reset position
    property bool fresh: false
    function repaint() { if (!Theme.milk) canvas.requestPaint(); }
    onValuesChanged: { fresh = true; repaint(); }
    onValues2Changed: { fresh = true; repaint(); }
    onShownMaxChanged: repaint()
    onStrokeChanged: repaint()
    Connections { target: Theme; function onMilkChanged() { spark.repaint(); } }

    // Milk: as geometry. A canvas is ready two frames after its numbers, and each would draw the whole sheet
    Loader {
        anchors.fill: parent
        active: Theme.milk
        sourceComponent: Shape {
            id: shape
            // On a window its joints, painted twice, would be as dense as a picture: once and as a whole
            readonly property color line: spark.bare ? Qt.rgba(1, 1, 1, 1) : spark.stroke
            opacity: spark.bare ? Theme.onDye.a : 1
            layer.enabled: spark.bare
            preferredRendererType: Shape.CurveRenderer
            LinearGradient {
                id: fade
                y2: spark.height
                GradientStop { position: 0; color: Qt.alpha(spark.stroke, 0.26 * spark.stroke.a) }
                GradientStop { position: 1; color: Qt.alpha(spark.stroke, 0) }
            }
            // The curve, and with `closed` the area under it
            function trace(vals, closed) {
                if (vals.length < 2 || width <= 0) return "";
                const dx = spark.dx, x0 = width - spark.lineWidth - dx * (vals.length - 1);
                const f = v => v.toFixed(2), y = v => f(spark.yAt(v / spark.shownMax));
                let d = "M" + f(x0) + " " + y(vals[0]);
                for (let i = 1; i < vals.length; i++) {
                    const xb = x0 + dx * i, cx = f(xb - dx / 2);
                    d += "C" + cx + " " + y(vals[i - 1]) + " " + cx + " " + y(vals[i]) + " " + f(xb) + " " + y(vals[i]);
                }
                return closed ? d + "L" + f(width - spark.lineWidth) + " " + f(height) + "L" + f(x0) + " " + f(height) + "Z" : d;
            }
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillColor: "transparent"
                fillGradient: spark.bare ? null : second
                PathSvg { path: shape.trace(spark.values2, true) }
            }
            LinearGradient {
                id: second
                y2: spark.height
                GradientStop { position: 0; color: Qt.alpha(spark.stroke, 0.26 * 0.45 * spark.stroke.a) }
                GradientStop { position: 1; color: Qt.alpha(spark.stroke, 0) }
            }
            ShapePath {
                strokeColor: Qt.alpha(shape.line, 0.45 * shape.line.a)
                strokeWidth: spark.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: shape.trace(spark.values2, false) }
            }
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillColor: spark.bare ? "transparent" : Theme.window(spark.stroke)
                fillGradient: spark.open || spark.bare ? null : fade
                PathSvg { path: shape.trace(spark.values, true) }
            }
            ShapePath {
                strokeColor: spark.open ? "transparent" : shape.line
                strokeWidth: spark.open ? -1 : spark.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: shape.trace(spark.values, false) }
            }
        }
    }

    Canvas {
        id: canvas
        visible: !Theme.milk
        width: spark.width + spark.dx
        height: spark.height
        x: spark.flow ? 0 : -spark.dx
        onWidthChanged: spark.repaint()
        onHeightChanged: spark.repaint()

        onPainted: {
            if (!spark.fresh) return;
            spark.fresh = false;
            if (!spark.flow) return;
            glide.stop();
            canvas.x = 0;
            glide.start();
        }
        NumberAnimation {
            id: glide
            target: canvas
            property: "x"
            from: 0
            to: -spark.dx
            duration: spark.interval
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const max = spark.shownMax;
            const dx = spark.dx;
            const draw = (vals, col, part) => {
                // (milk: the alpha of a color says what it is)
                const alpha = Theme.milk ? part * col.a : part;
                if (vals.length < 2) return;
                // newest sample at the canvas' right edge
                // (in milk it rests: its round end has to be inside)
                const x0 = width - (spark.flow ? 0 : spark.lineWidth) - dx * (vals.length - 1);
                const y = v => spark.yAt(v / max);
                ctx.beginPath();
                ctx.moveTo(x0, y(vals[0]));
                for (let i = 1; i < vals.length; i++) {
                    const xa = x0 + dx * (i - 1), xb = x0 + dx * i;
                    const cx = (xa + xb) / 2;
                    ctx.bezierCurveTo(cx, y(vals[i - 1]), cx, y(vals[i]), xb, y(vals[i]));
                }
                ctx.lineWidth = spark.lineWidth;
                ctx.lineJoin = "round";
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.rgba(col.r, col.g, col.b, alpha);
                ctx.stroke();
                ctx.lineTo(width, height);
                ctx.lineTo(x0, height);
                ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, height);
                g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0.26 * alpha));
                g.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0));
                ctx.fillStyle = g;
                ctx.fill();
            };
            draw(spark.values2, spark.stroke, 0.45);
            draw(spark.values, spark.stroke, 1);
        }
    }
}

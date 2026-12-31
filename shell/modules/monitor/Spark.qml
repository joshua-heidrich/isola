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
    property bool flow: true
    property color stroke: Theme.accent
    property color stroke2: Theme.text      // milk: the second one
    property real lineWidth: 2.5
    property bool ground: false    // milk: a quiet area under it, which runs out to nothing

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
    readonly property real padBottom: lineWidth / 2 + 1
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

    // Milk: as geometry, and on glass (Trace.qml)
    Loader {
        anchors.fill: parent
        active: Theme.milk
        sourceComponent: Trace { host: spark }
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
                const alpha = part;
                if (vals.length < 2) return;
                // newest sample at the canvas' right edge
                const x0 = width - dx * (vals.length - 1);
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

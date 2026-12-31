// =============================================================================
// The next hours of the weather island: hour and sky on top, below them the
// temperature as one smooth line with its value above every hour, and the
// chance of rain where there is one. The line draws itself when the island
// opens.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"

Item {
    id: strip

    property var hours: []              // [{ label, icon, temp, rain }]
    property bool live: true

    readonly property int n: hours.length
    readonly property real cell: width / Math.max(1, n)
    readonly property real lo: hours.reduce((m, h) => Math.min(m, h.temp), 99)
    readonly property real hi: hours.reduce((m, h) => Math.max(m, h.temp), -99)
    readonly property bool wet: hours.some(h => h.rain >= 10)
    // Where the line may run; a flat day stays a calm line in the middle
    readonly property int lineTop: 104
    readonly property int swing: 40
    function px(i) { return (i + 0.5) * cell; }
    function py(i) { return lineTop + (hi === lo ? swing / 2 : swing * (hi - hours[i].temp) / Math.max(4, hi - lo)); }

    // Smooth through every point (Catmull-Rom as beziers), run out flat to
    // both edges
    readonly property string line: {
        if (n < 2 || width <= 0) return "";
        const p = [{ x: 0, y: py(0) }];
        for (let i = 0; i < n; i++) p.push({ x: px(i), y: py(i) });
        p.push({ x: width, y: py(n - 1) });
        let d = "M " + p[0].x + " " + p[0].y;
        for (let i = 0; i < p.length - 1; i++) {
            const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], e = p[Math.min(p.length - 1, i + 2)];
            d += " C " + (b.x + (c.x - a.x) / 6) + " " + (b.y + (c.y - a.y) / 6)
                + " " + (c.x - (e.x - b.x) / 6) + " " + (c.y - (e.y - b.y) / 6) + " " + c.x + " " + c.y;
        }
        return d;
    }
    readonly property int floor: lineTop + swing + 26
    implicitHeight: floor + (wet ? 26 : 0)

    // How far the line has been drawn
    property real drawn: live ? 1 : 0
    Behavior on drawn { NumberAnimation { duration: strip.live ? 620 : 0; easing.type: Easing.OutCubic } }

    Item {
        width: strip.width * strip.drawn
        height: strip.floor
        clip: true
        Shape {
            width: strip.width
            height: strip.floor
            preferredRendererType: Shape.CurveRenderer
            // (milk: quiet milk that runs out, the clear glass is the line)
            LinearGradient {
                id: fade
                x1: 0; y1: strip.lineTop; x2: 0; y2: strip.floor
                GradientStop { position: 0; color: Theme.milk ? Qt.alpha(Theme.chip, 0.8 * Theme.chip.a) : Theme.liquid ? Theme.fog(Theme.solidAccent, 1) : Theme.trace(Theme.accent, 0.26) }
                GradientStop { position: 1; color: Theme.milk ? Qt.alpha(Theme.chip, 0) : Theme.liquid ? Theme.fog(Theme.solidAccent, 0) : Theme.trace(Theme.accent, 0) }
            }
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillColor: Theme.fill
                fillGradient: fade
                PathSvg { path: strip.line === "" ? "" : strip.line + " L " + strip.width + " " + strip.floor + " L 0 " + strip.floor + " Z" }
            }
        }
        // Solid, and made clear as a whole: where its pieces meet they lie on each other
        Shape {
            width: strip.width
            height: strip.floor
            opacity: Theme.milk ? Theme.accent.a : 1
            layer.enabled: Theme.milk
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.milk ? Qt.alpha(Theme.accent, 1) : Theme.accent
                strokeWidth: Theme.liquid ? 6 : 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg { path: strip.line }
            }
        }
    }

    Repeater {
        model: strip.hours
        Item {
            id: hour
            required property var modelData
            required property int index
            readonly property bool first: index === 0
            x: strip.px(index) - width / 2
            width: strip.cell
            height: strip.height

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: hour.modelData.label
                color: hour.first ? Theme.text : Theme.textDim
                font { family: Theme.font; pixelSize: Theme.fontCaption; bold: hour.first }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 26
                text: hour.modelData.icon
                color: Theme.accent
                font { family: Theme.font; pixelSize: Theme.islandFontSize + 6 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: strip.py(hour.index) - height - 8
                text: hour.modelData.temp + "°"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
            }
            // Right now
            Rectangle {
                visible: hour.first
                anchors.horizontalCenter: parent.horizontalCenter
                y: strip.py(0) - height / 2
                width: 13
                height: 13
                radius: 999
                color: Theme.text
                border.width: Theme.liquid ? 0 : 3
                border.color: Theme.accent
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: strip.floor + 2
                visible: hour.modelData.rain >= 10
                text: "󰖌" + hour.modelData.rain + "%"
                color: hour.modelData.rain >= 50 ? Theme.accent : Theme.textDim
                font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: hour.modelData.rain >= 50 }
            }
        }
    }
}

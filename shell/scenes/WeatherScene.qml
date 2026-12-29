// =============================================================================
// Weather scene: the sky and the temperature grow out of the bar. Under them the
// next hours hang on one thread of glass that runs through the whole picture,
// high where it is warm; at the bottom the week, every day a span between its
// coldest and its warmest hour.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"
import "../liquid"
import "../services"

Scene {
    id: s
    readonly property var d: panel
    readonly property var now: d.current
    readonly property real side: 0.075 * w
    readonly property var hours: d.hours
    readonly property var days: d.days

    // ---- Now ----
    Flight {
        id: hero
        x: s.side - 20; y: 210
        width: heroRow.width; height: heroRow.height
        Row {
            id: heroRow
            spacing: 90
            height: 420
            Item {
                width: sky.implicitWidth; height: parent.height
                Morph { id: sky; anchors.centerIn: parent; text: s.now ? SystemState.weatherIcon(s.now.code) : SystemState.weatherText.split(" ")[0] || "󰖐"; color: Theme.text; font { family: Theme.font; pixelSize: 520; weight: Font.Bold } }
            }
            Item {
                width: temp.implicitWidth; height: parent.height
                Morph { id: temp; anchors.verticalCenter: parent.verticalCenter; text: s.now ? s.now.temp + "°" : SystemState.weatherTemp; color: Theme.text; font { family: Theme.font; pixelSize: 540; weight: Font.ExtraBold; letterSpacing: -34 } }
            }
        }
    }
    Column {
        x: s.w - s.side - width; y: hero.y + 24
        width: 0.33 * s.w
        spacing: 26
        Rise {
            depth: 0.8; width: parent.width; height: 120
            Word { width: parent.width; text: s.now ? SystemState.weatherDescribe(s.now.code) : SystemState.weatherCity; size: 88 }
        }
        Repeater {
            model: s.now ? [["Feels like", s.now.feels + "°"], ["Wind", s.now.wind + " km/h"], ["Humidity", s.now.humidity + " %"], ["UV", s.now.uv], ["Sun", s.now.sunrise + "  " + s.now.sunset]] : []
            Rise {
                required property var modelData
                depth: 0.6; width: 0.33 * s.w; height: 48
                Word { text: parent.modelData[0]; size: 38; dim: true }
                Word { x: 330; text: parent.modelData[1]; size: 38 }
            }
        }
    }

    // ---- The next hours, on a thread ----
    Item {
        id: strip
        x: 0; y: 770
        width: s.w; height: 540
        readonly property int n: s.hours.length
        readonly property real cell: (s.w - 2 * s.side) / Math.max(1, n - 1)
        readonly property real lo: s.hours.reduce((m, h) => Math.min(m, h.temp), 99)
        readonly property real hi: s.hours.reduce((m, h) => Math.max(m, h.temp), -99)
        function px(i) { return s.side + i * cell; }
        function py(i) { return 130 + (hi === lo ? 60 : 130 * (hi - s.hours[i].temp) / Math.max(4, hi - lo)); }
        readonly property string line: {
            if (n < 2) return "";
            const p = [{ x: -40, y: py(0) }];
            for (let i = 0; i < n; i++) p.push({ x: px(i), y: py(i) });
            p.push({ x: s.w + 40, y: py(n - 1) });
            let t = "M " + p[0].x + " " + p[0].y;
            for (let i = 0; i < p.length - 1; i++) {
                const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], e = p[Math.min(p.length - 1, i + 2)];
                t += " C " + (b.x + (c.x - a.x) / 6) + " " + (b.y + (c.y - a.y) / 6) + " " + (c.x - (e.x - b.x) / 6) + " " + (c.y - (e.y - b.y) / 6) + " " + c.x + " " + c.y;
            }
            return t;
        }
        // It is spun from the left to the right
        property real spun: s.open ? 1 : 0
        Behavior on spun { NumberAnimation { duration: s.open ? 1100 : 180; easing.type: Easing.OutCubic } }
        Item {
            width: strip.width * strip.spun; height: strip.height
            clip: true
            opacity: Math.min(1, 3 * strip.spun)
            Shape {
                width: strip.width; height: strip.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Theme.text; strokeWidth: 9; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: strip.line } }
            }
        }
        Repeater {
            model: s.hours
            Rise {
                id: hour
                required property var modelData
                required property int index
                depth: 0.8
                x: strip.px(index) - width / 2; y: strip.py(index) - 104
                width: 150; height: 430
                Word { anchors.horizontalCenter: parent.horizontalCenter; visible: hour.index === 0 || hour.modelData.temp !== s.hours[hour.index - 1].temp; text: hour.modelData.temp + "°"; size: 60; leftPadding: 16 }
                Word { anchors.horizontalCenter: parent.horizontalCenter; y: 146; text: hour.modelData.icon; size: 54 }
                Word { anchors.horizontalCenter: parent.horizontalCenter; y: 226; text: hour.modelData.label; size: hour.index === 0 ? 34 : 28; dim: hour.index > 0 }
                Word { anchors.horizontalCenter: parent.horizontalCenter; y: 268; visible: hour.modelData.rain >= 10; text: hour.modelData.rain + " %"; size: 28; tone: Theme.accent }
                // how likely it rains hangs from the thread, like water about to fall
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 322; width: 12; height: 12 + 0.9 * hour.modelData.rain; visible: hour.modelData.rain >= 10; radius: 6; color: Theme.accent }
            }
        }
    }

    // ---- The week ----
    Item {
        id: week
        x: s.side; y: 1370
        width: s.w - 2 * s.side; height: 260
        readonly property real cell: width / Math.max(1, s.days.length)
        Repeater {
            model: s.days
            Rise {
                id: one
                required property var modelData
                required property int index
                depth: 0.5
                x: index * week.cell; width: week.cell - 40; height: 250
                readonly property real range: Math.max(1, s.d.weekMax - s.d.weekMin)
                readonly property real len: width - 80
                Word { text: one.index === 0 ? "Today" : one.modelData.label; size: 34; dim: one.index > 0 }
                Word { y: 56; text: one.modelData.icon; size: 76 }
                Word { x: 108; y: 84; text: one.modelData.min + "°"; size: 34; dim: true }
                Word { x: 196; y: 74; text: one.modelData.max + "°"; size: 48 }
                // (glass does not lie on glass: the track stops where the span is)
                Rectangle { y: 186; width: span.x - 12; visible: width > 7; height: 7; radius: 4; color: Theme.trace(Theme.text, 0.2) }
                Rectangle { y: 186; x: span.x + span.width + 12; width: one.len - x; visible: width > 7; height: 7; radius: 4; color: Theme.trace(Theme.text, 0.2) }
                Rectangle {
                    id: span
                    y: 184; height: 11; radius: 6
                    x: one.len * (one.modelData.min - s.d.weekMin) / one.range
                    width: Math.max(14, one.len * (one.modelData.max - one.modelData.min) / one.range)
                    color: Theme.text
                }
            }
        }
    }

    Rise {
        present: s.d.failed || !s.now && !s.d.loading
        x: s.side; y: 1630; width: 1200; height: 44
        Word { size: 32; dim: true; text: (s.d.offline ? "No connection" : "The forecast is not reachable") + (s.d.since > 0 ? ", last seen " + Qt.formatTime(new Date(1000 * s.d.since), "HH:mm") : "") }
        Touch { onClicked: s.d.reload() }
    }
}

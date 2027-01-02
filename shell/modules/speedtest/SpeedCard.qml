// One direction in the speed test sheet: the ring with the live number, the
// ends of its scale, and the run as a flowing line at the foot of the card.
// Measuring shows the latest second, at rest the best one.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../theme"
import ".."
import "../monitor"

Plate {
    id: card
    glassRole: Plate.Plot

    property string label: ""
    property var lane: null          // SpeedLane
    property bool live: false
    property real fullScale: 100
    property int seconds: 12

    readonly property var samples: lane.samples
    readonly property bool measured: samples.length > 0
    readonly property real value: !measured ? 0 : live ? samples[samples.length - 1] : lane.peak
    // What ring and number show right now, on the way to the value
    property real shown: value
    Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    property real scaleMax: fullScale
    Behavior on scaleMax { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

    function speed(v) { return v === 0 ? "0" : v < 10 ? v.toFixed(1) : String(Math.round(v)); }

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 1
    radius: Theme.slab(24)
    emblem: Theme.skin.glyphic ? "󰓅" : ""; emblemLit: live ? 0.5 : 0
    // (milk on a pale sheet needs more of it to stand out)
    readonly property bool pale: Theme.milk && Theme.lightScheme
    color: Theme.veil(Theme.text, live ? (pale ? 0.2 : 0.09) : pale ? 0.13 : Theme.milk ? 0.075 : 0.05)
    Behavior on color { ColorAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 30
        spacing: 0
        opacity: card.live || card.measured ? 1 : 0.45
        Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

        RowLayout {
            Layout.fillWidth: true
            Eyebrow { text: card.label; accent: card.live }
            Item { Layout.fillWidth: true }
            DimText {
                text: card.live && !card.measured ? "Connecting…"
                    : card.measured ? "average " + card.speed(card.lane.average)
                    : ""
            }
        }

        Item {
            id: dial
            readonly property real line: 14
            readonly property real r: width / 2 - line
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 18
            implicitWidth: Theme.milk ? 330 : 280
            implicitHeight: implicitWidth

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {   // track
                    strokeColor: Theme.trace(Theme.text, 0.10)
                    strokeWidth: dial.line
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: dial.width / 2; centerY: dial.height / 2; radiusX: dial.r; radiusY: dial.r; startAngle: 135; sweepAngle: 270 }
                }
                ShapePath {   // value
                    strokeColor: card.shown > 0 ? Theme.accent : "transparent"
                    strokeWidth: dial.line
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: dial.width / 2; centerY: dial.height / 2; radiusX: dial.r; radiusY: dial.r
                        startAngle: 135
                        sweepAngle: 270 * Math.max(0.001, Math.min(1, card.shown / card.scaleMax))
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0
                BigText {
                    Layout.alignment: Qt.AlignHCenter
                    text: card.live || card.measured ? card.speed(card.shown) : "–"
                    color: Theme.milk && !card.live && !card.measured ? Theme.textDim : Theme.figure
                    font.pixelSize: Theme.clearType ? 96 : 72
                }
                Eyebrow { Layout.alignment: Qt.AlignHCenter; text: "MBIT/S"; accent: card.live }
            }

            // The ends of the scale, under the ends of the ring
            Repeater {
                model: [-1, 1]
                Text {
                    required property int modelData
                    x: dial.width / 2 + modelData * dial.r * Math.SQRT1_2 - width / 2
                    y: dial.height / 2 + dial.r * Math.SQRT1_2 + 16
                    text: modelData < 0 ? "0" : card.fullScale
                    color: Theme.textDim
                    opacity: 0.8
                    font { family: Theme.font; pixelSize: 12; bold: true }
                }
            }
        }

        // Starts from zero, so the first reading already draws a line; one
        // run fills the width
        Spark {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 14
            values: card.measured ? [0, ...card.samples] : []
            fixedMax: card.fullScale
            capacity: card.seconds
            lineWidth: 3
            ground: true
            stroke: card.live ? Theme.accent : Theme.textDim
        }
    }
}

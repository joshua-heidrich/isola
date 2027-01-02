// One job of the background list (Jobs.qml) in the System sheet: a turning
// arc, what it is and what it is at, how far or since when.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../theme"
import "../monitor"

Plate {
    id: row
    glassRole: Plate.Reading

    property var job: ({})
    property real now: Date.now() / 1000
    Timer { interval: 10000; running: row.visible; repeat: true; triggeredOnStart: true; onTriggered: row.now = Date.now() / 1000 }
    readonly property int minutes: Math.max(0, Math.floor((now - (job.started || now)) / 60))

    implicitHeight: 64
    radius: Theme.slab(24)
    clip: true

    // The part that is done, when the job knows it
    Rectangle {
        height: parent.height
        radius: Theme.slab(24)
        width: row.job.total > 0 ? Math.max(48, parent.width * row.job.done / row.job.total) : 0
        color: Theme.milk ? Theme.chosen : Theme.veil(Theme.accent, 0.14)
        Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 26
        spacing: 16

        Shape {
            implicitWidth: 22
            implicitHeight: 22
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.accent
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 11; centerY: 11; radiusX: 9; radiusY: 9; startAngle: -90; sweepAngle: 250 }
            }
            RotationAnimation on rotation { running: row.visible; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
        }
        Text {
            text: row.job.title ?? ""
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
        }
        DimText {
            Layout.fillWidth: true
            text: row.job.item ?? ""
            elide: Text.ElideRight
        }
        Text {
            visible: row.job.kind === "build" && row.job.total > 0
            text: row.job.done + " of " + row.job.total + " built"
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
        }
        DimText {
            text: row.minutes < 1 ? "just started" : "for " + row.minutes + " min"
        }
    }
}

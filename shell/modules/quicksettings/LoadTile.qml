// CPU, RAM or GPU load as a ring with its icon in the middle - what the
// load pill shows as numbers, grown up. Same colors as there (Theme.level).
// The ring sweeps up from empty when the island opens. A click opens the
// Activity sheet on this value.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../theme"
import "../../liquid"
import ".."

Plate {
    id: tile

    property string icon: ""
    property string label: ""
    property int load: 0
    property bool live: true            // false: island closed, ring empty
    signal clicked()

    readonly property color tone: Theme.level((load - 40) / 55)
    property real shown: live ? load / 100 : 0
    Behavior on shown { NumberAnimation { duration: tile.live ? 650 : 0; easing.type: Easing.OutCubic } }

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: Theme.liquid ? 158 : 80
    radius: Theme.cardRadius
    color: Theme.card
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { Spring { kind: "press" } }
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    emblem: glyphic ? icon : ""; near: area.containsMouse
    HoverGlow { reach: 130 }
    // With its icon as the ground: how far along, at the foot
    Rectangle {
        visible: tile.glyphic
        x: 16; y: parent.height - 14; width: parent.width - 32; height: 5; radius: 2.5
        color: Theme.trace(Theme.text, 0.12)
        Rectangle { height: 5; radius: 2.5; width: Math.max(5, parent.width * tile.shown); color: tile.tone; Behavior on color { ColorAnimation { duration: 400 } } }
    }

    // Glass: no ring, the digits themselves are the gauge
    Column {
        visible: Theme.liquid
        anchors.centerIn: parent
        spacing: 2
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Vessel {
                text: String(tile.load).padStart(2, "0")
                value: tile.shown
                tone: tile.tone
                font.pixelSize: 84
            }
            Text {
                anchors { bottom: parent.bottom; bottomMargin: 18 }
                text: "%"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: 22; bold: true }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }

    RowLayout {
        visible: !Theme.liquid
        anchors.fill: parent
        anchors.leftMargin: tile.glyphic ? 16 : 14
        anchors.bottomMargin: tile.glyphic ? 12 : 0
        anchors.rightMargin: 12
        spacing: 13

        Item {
            id: ring
            visible: !tile.glyphic
            implicitWidth: 52
            implicitHeight: 52
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 5
                    strokeColor: Theme.trace(Theme.text, 0.12)
                    fillColor: "transparent"
                    PathAngleArc { centerX: 26; centerY: 26; radiusX: 23; radiusY: 23; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeWidth: 5
                    strokeColor: tile.tone
                    Behavior on strokeColor { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 26; centerY: 26; radiusX: 23; radiusY: 23; startAngle: -90; sweepAngle: Math.max(1, 360 * tile.shown) }
                }
            }
            Text {
                anchors.centerIn: parent
                text: tile.icon
                color: Theme.text
                font { family: Theme.font; pixelSize: 20 }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: tile.glyphic ? -2 : 0
            Text {
                Layout.fillWidth: true
                text: tile.load + "%"
                color: Theme.text
                font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
            }
            Text {
                Layout.fillWidth: true
                text: tile.label
                color: Theme.textDim
                font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow }
            }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
}

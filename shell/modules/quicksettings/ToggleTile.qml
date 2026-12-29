// Small switch of the quick settings grid: glyph over a word. The whole
// tile fills with the accent while on; the glyph gives a little kick on
// every switch.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: tile

    property string icon: ""
    property string label: ""
    property bool on: false
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: Theme.liquid ? 88 : 74
    radius: Theme.cardRadius
    color: on ? Theme.fill : Theme.card
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    scale: area.pressed ? 0.94 : 1
    Behavior on scale { Spring { kind: "press" } }
    HoverGlow { onAccent: tile.on; reach: 110 }

    onOnChanged: if (visible) kick.restart()
    onIconChanged: if (visible) kick.restart()

    Column {
        anchors.centerIn: parent
        spacing: Theme.liquid ? 0 : 3
        Text {
            id: glyph
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.icon
            color: tile.on ? Theme.accentFg : Theme.idle
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.liquid ? 46 : 24 }
            SequentialAnimation {
                id: kick
                NumberAnimation { target: glyph; property: "scale"; to: 0.78; duration: 60; easing.type: Easing.OutCubic }
                Spring { target: glyph; property: "scale"; to: 1; kind: "pop" }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            color: tile.on ? Theme.accentFg : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.headFont; pixelSize: Theme.fontEyebrow; bold: tile.on }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
}

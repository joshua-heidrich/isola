// Milk: one reading of the system, a figure over a word and a thin gauge at the foot.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: tile

    property string label: ""
    property string value: ""
    property real part: 0               // 0..1, the gauge
    property bool live: true            // false: island closed, gauge empty
    property color tone: Theme.text
    signal clicked()

    property real shown: live ? part : 0
    Behavior on shown { NumberAnimation { duration: tile.live ? 650 : 0; easing.type: Easing.OutCubic } }

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 84
    radius: Theme.cardRadius
    color: Theme.card
    scale: area.pressed ? 0.94 : 1
    Behavior on scale { Spring { kind: "press" } }
    HoverGlow { reach: 110 }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 11 }
        spacing: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.value
            color: tile.tone
            Behavior on color { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
            font { family: Theme.headFont; pixelSize: 26; bold: true }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            color: Theme.textDim
            font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow }
        }
    }
    Rectangle {
        x: 20; y: parent.height - 13; width: parent.width - 40; height: 4; radius: 2
        color: Theme.trace(Theme.text, 0.14)
        Rectangle { height: 4; radius: 2; width: Math.max(4, parent.width * Math.min(1, tile.shown)); color: tile.tone }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
}

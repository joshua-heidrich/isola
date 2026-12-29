// Small capsule action in a section header (Wi-Fi, Power, Do not disturb):
// accent fill when `on`, a quiet one otherwise.
import QtQuick
import "../../theme"
import ".."

Plate {
    id: chip

    property string label: ""
    property bool on: false
    signal clicked()

    implicitWidth: hcLabel.implicitWidth + 26
    implicitHeight: hcLabel.implicitHeight + 14
    radius: Theme.pill
    color: on ? Theme.accent : Theme.card
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    HoverGlow { onAccent: chip.on; reach: 90 }

    Text {
        id: hcLabel
        anchors.centerIn: parent
        text: chip.label
        color: chip.on ? Theme.accentFg : Theme.text
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: chip.on }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: chip.clicked()
    }
}

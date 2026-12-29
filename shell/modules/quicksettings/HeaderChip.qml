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
    color: on ? Theme.fill : Theme.card
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    HoverGlow { onAccent: chip.on; reach: 90 }

    // The sign and the word apart: the first may come from another font
    component Part: Text {
        color: chip.on ? Theme.accentFg : Theme.idle
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: chip.on }
    }
    readonly property int cut: /^[\uD800-\uDBFF\uE000-\uF8FF]/.test(label) ? label.indexOf(" ") : -1
    Row {
        id: hcLabel
        anchors.centerIn: parent
        spacing: 7
        Part { visible: chip.cut > 0; text: chip.label.slice(0, Math.max(0, chip.cut)); anchors.verticalCenter: parent.verticalCenter }
        Part { text: chip.label.slice(chip.cut + 1) }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: chip.clicked()
    }
}

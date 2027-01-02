// One selectable device in a dropdown (Bluetooth device, audio sink/source):
// icon, name, a check mark when active or an hourglass while busy.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: row

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool busy: false
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 42
    radius: Theme.pill
    glassRole: Plate.Reading
    color: Theme.milk && active ? Theme.chosen : Theme.card
    HoverGlow { reach: 170 }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 10
        Text {
            text: row.icon
            color: row.active ? Theme.accent : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.islandFontSize + 2 }
        }
        Text {
            Layout.fillWidth: true
            text: row.label
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.islandFontSize - 1 }
            elide: Text.ElideRight
        }
        Text {
            text: row.busy ? "󰔟" : (row.active ? "󰄬" : "")
            color: Theme.accent
            font { family: Theme.font; pixelSize: Theme.islandFontSize + 1; bold: true }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: row.clicked()
    }
}

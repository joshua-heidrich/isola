// Head of a detail page: back disc, title, and the page's own controls on
// the right (default children).
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

RowLayout {
    id: head

    property string title: ""
    default property alias actions: slot.data
    signal back()

    Layout.fillWidth: true
    Layout.bottomMargin: 6
    spacing: 14

    Plate {
        id: disc
        implicitWidth: 40
        implicitHeight: 40
        radius: Theme.pill
        color: Theme.card
        scale: area.pressed ? 0.9 : 1
        Behavior on scale { Spring { kind: "press" } }
        HoverGlow { reach: 60 }
        Text {
            anchors.centerIn: parent
            // The arrow leans into its direction under the pointer
            anchors.horizontalCenterOffset: area.containsMouse ? -3 : -1
            Behavior on anchors.horizontalCenterOffset { Spring { kind: "press" } }
            text: "󰅁"
            color: Theme.text
            font { family: Theme.font; pixelSize: 24 }
        }
        MouseArea { id: area; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: head.back() }
    }
    Text {
        Layout.fillWidth: true
        text: head.title
        color: Theme.text
        elide: Text.ElideRight
        font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
    }
    Row { id: slot; spacing: 8 }
}

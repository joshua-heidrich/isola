// Milk: cards that lead somewhere, as rows of one pane. A hairline between them begins where their text does
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: group

    default property alias rows: col.data
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight
    radius: Theme.slab(20)
    color: Theme.card
    ColumnLayout { id: col; anchors { left: parent.left; right: parent.right } spacing: 0 }
    Repeater {
        model: Math.max(0, col.children.length - 1)
        Hairline {
            required property int index
            readonly property Item over: col.children[index]
            x: 72
            y: over ? over.y + over.height : 0
            width: group.width - x - 14
        }
    }
}

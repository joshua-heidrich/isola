// Milk: cards that lead somewhere, as rows of one pane. A hairline between them begins where their text does
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: group

    default property alias rows: col.data
    property bool bare: false           // no pane of its own: only the chosen row has one
    property bool seamless: false
    // A single fill avoids a seam between antialiased edges at fractional scales.
    readonly property bool sharedFill: seamless && !bare && col.children.length > 0
        && Array.from(col.children).every(row => row.fullyOpen)
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight
    radius: Theme.slab(20)
    color: Qt.alpha(Theme.card, bare ? 0 : Theme.card.a)
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    Rectangle {
        anchors.fill: parent
        topLeftRadius: group.radius; topRightRadius: group.radius
        bottomLeftRadius: group.radius; bottomRightRadius: group.radius
        color: Theme.fill
        visible: group.sharedFill
    }
    ColumnLayout { id: col; anchors { left: parent.left; right: parent.right } spacing: 0 }
    Repeater {
        model: group.seamless ? 0 : Math.max(0, col.children.length - 1)
        Hairline {
            required property int index
            readonly property Item over: col.children[index]
            readonly property Item under: col.children[index + 1]
            // (where clear glass begins there is an edge already)
            visible: !group.bare && (over?.open ?? false) === (under?.open ?? false)
            x: over?.signed ? 96 : 72
            y: over ? over.y + over.height : 0
            width: group.width - x - 14
        }
    }
}

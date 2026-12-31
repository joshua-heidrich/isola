// One row of a list. Milk: it has no box. A hairline that begins where its text does parts it from the next one,
// and under the pointer there is a faint pane. Elsewhere it is a card in `box`.
import QtQuick
import "../theme"

Plate {
    id: ruled

    property color box: Theme.card
    property real textAt: 0             // where the hairline begins
    property bool last: false
    property bool hovers: true

    radius: Theme.slab(18)
    color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : box
    HoverField { visible: Theme.milk; enabled: visible; active: Theme.milk && ruled.hovers && over.hovered; radius: ruled.radius }
    HoverHandler { id: over; enabled: Theme.milk && ruled.hovers }
    Hairline {
        visible: Theme.milk && !ruled.last
        x: ruled.textAt
        y: ruled.height - height
        width: ruled.width - x - 14
    }
}

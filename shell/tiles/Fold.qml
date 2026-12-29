// A tile that is not always there: folds away together with its gap in a row.
import QtQuick
import "../theme"
Item {
    id: fold
    property bool on: true
    property real gap: 7
    property real tall: 52
    default property alias tile: slot.data
    property real there: on ? 1 : 0
    Behavior on there { Spring { kind: "snappy" } }
    readonly property real k: Math.max(0, Math.min(1, there))
    readonly property real natural: slot.childrenRect.width
    width: (natural + gap) * k - gap
    height: tall
    opacity: Math.max(0, 1.6 * k - 0.6)
    visible: k > 0.001
    enabled: on
    Item { id: slot; transformOrigin: Item.Left; scale: 0.8 + 0.2 * fold.k; height: fold.tall; width: 1 }
}

// Where the one pane of a list is, on which the chosen tile lies (Monitor.qml). Its front leaves at once, its end follows.
import QtQuick
import "../../theme"
import ".."

QtObject {
    id: passage

    property real begin: 0              // where it is going: the chosen tile
    property real end: 0
    property bool live: false           // false: it is there without a way
    property real rear: begin
    property real front: end
    Behavior on rear { id: heel; enabled: passage.live && Theme.milk; Spring { kind: heel.targetValue > passage.rear ? "opening" : "snappy" } }
    Behavior on front { id: toe; enabled: passage.live && Theme.milk; Spring { kind: toe.targetValue > passage.front ? "snappy" : "opening" } }
}

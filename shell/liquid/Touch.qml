// =============================================================================
// Glass look: something to press. No field lights up: the thing itself comes
// closer under the pointer and gives way under the finger; the light a press
// sends through the glass comes from the renderer. `of` is what moves.
// =============================================================================
import QtQuick
import "../theme"

MouseArea {
    id: touch

    property Item of: parent
    property real near: 1.07            // how much closer it comes
    property real room: 14              // reach beyond what is drawn
    readonly property bool over: containsMouse

    anchors { fill: parent; margins: -room }
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

    property real size: pressed ? 0.93 : over ? near : 1
    Behavior on size { Spring { kind: touch.pressed ? "press" : "touch" } }
    Binding { target: touch.of; property: "scale"; value: touch.size }
}

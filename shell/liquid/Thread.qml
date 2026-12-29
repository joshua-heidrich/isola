// =============================================================================
// Glass look: a value on a thread of glass, with a bead to drag (thread.frag).
// Only draws; whoever uses it handles the pointer. `frozen` shows the thread as
// ice, for what is muted or cannot be moved.
// =============================================================================
import QtQuick
import "../theme"

ShaderEffect {
    id: thread

    property real value: 0              // 0..1
    property bool frozen: false
    property bool held: false
    property bool lively: true          // false: `value` flows by itself (a song)
    property color tone: Theme.accent
    property real thick: held ? 4 : 3
    readonly property real lean: 1
    property real r: held ? 14 : 11
    Behavior on thick { Spring { kind: "snappy" } }
    Behavior on r { Spring { kind: "pop" } }

    // The bead leads, a second point follows it: the distance is the neck
    readonly property real goal: inset + r + value * (width - 2 * inset - 2 * r)
    property real at: goal
    Behavior on at { enabled: thread.lively; SmoothedAnimation { velocity: -1; duration: thread.held ? 40 : 170 } }
    property real tail: at
    Behavior on tail { SmoothedAnimation { velocity: -1; duration: 260 } }
    readonly property real pull: Math.abs(at - tail) < 0.6 ? 0 : at - tail

    readonly property real inset: 3
    readonly property size size: Qt.size(width, height)
    property color full: frozen ? Theme.textDim : tone
    readonly property color rest: Theme.trace(Theme.text, 0.2)
    readonly property color bead: thread.full
    Behavior on full { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
    implicitHeight: 34
    fragmentShader: Qt.resolvedUrl("thread.frag.qsb")
}

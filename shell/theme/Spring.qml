// =============================================================================
// A NumberAnimation that moves like one of the shell's springs (Theme.springs:
// pop, snappy, smooth, press). Drop-in wherever a NumberAnimation goes:
//   Behavior on x { Spring { kind: "snappy" } }
//   NumberAnimation-style transitions: Spring { property: "scale"; from: 0.9; to: 1 }
// =============================================================================
import QtQuick

NumberAnimation {
    property string kind: "snappy"
    readonly property var spec: Theme.springs[kind] || Theme.springs.snappy

    duration: spec.ms
    easing.type: Easing.BezierSpline
    easing.bezierCurve: spec.curve
}

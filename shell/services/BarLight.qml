pragma Singleton
import QtQuick
import Quickshell
import "../theme"

// =============================================================================
// The one shine behind the bar of glyphs: where it is and how strong. The sign
// under the pointer calls it, it glides over (drawn by glyphs/Veil.qml).
// =============================================================================
Singleton {
    id: root
    property Item owner: null
    property real x: 0
    property real reach: 60
    property color color: Theme.accent
    property real strength: 0
    property real pulse: 0
    Behavior on x { enabled: root.strength > 0.05; Spring { kind: "smooth" } }
    Behavior on reach { Spring { kind: "smooth" } }
    Behavior on color { ColorAnimation { duration: 300 } }
    Behavior on strength { NumberAnimation { duration: root.owner ? 320 : 600; easing.type: Easing.OutCubic } }
    function at(sign, middle, wide, tone) {
        x = sign.mapToItem(null, middle, 0).x;
        reach = 40 + wide * 0.5; color = tone; owner = sign; strength = 1;
    }
    function leave(sign) { if (owner === sign) { owner = null; strength = 0; } }
    function flash() { beat.restart(); }
    SequentialAnimation { id: beat
        NumberAnimation { target: root; property: "pulse"; to: 1; duration: 90; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "pulse"; to: 0; duration: 520; easing.type: Easing.OutCubic } }
}

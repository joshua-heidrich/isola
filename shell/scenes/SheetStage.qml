// =============================================================================
// Glass look: the sheets (Activity, System, Shortcuts, speed test, wallpapers)
// are scenes like all the others and grow out of the bar. In the other looks they
// are windows of their own (ModalSheet.qml); this one follows their `shown`.
//   SheetStage { owner: monitor; bar: bar; part: "cpu"; scene: Component { … } }
// =============================================================================
import QtQuick
import "../theme"
import "../modules"

IslandPanel {
    id: stage

    required property var owner         // the Scope with `shown` and `close()`
    required property var bar
    property string part: "settings"    // where it comes from (GlassBar.part)

    host: bar.overlayLayer
    function follow() {
        if (!Theme.liquid) return;
        if (owner.shown && !expanded) openFrom(bar.pillRect("right", part));
        else if (!owner.shown && shown) close();
    }
    onExpandedChanged: if (!expanded && owner.shown) { if (owner.close) owner.close(); else owner.shown = false; }
    readonly property bool wanted: owner.shown
    onWantedChanged: follow()
}
